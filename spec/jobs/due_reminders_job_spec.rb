require "rails_helper"

RSpec.describe DueRemindersJob do
  include ActiveSupport::Testing::TimeHelpers

  let(:start) { Time.utc(2026, 3, 1, 8) }

  def borrow(**attrs)
    create(:borrowing, borrowed_at: start, **attrs)
  end

  def run_job_on(day)
    travel_to(start + day.days) { described_class.perform_now }
  end

  def mails
    ActionMailer::Base.deliveries
  end

  before { mails.clear }

  it "sends two mails over the life of a borrowing: on day 27 and on day 30" do
    borrow
    run_job_on(27)
    expect(mails.size).to eq(1)
    expect(mails.last.subject).to include("is due on 2026-03-31")
    run_job_on(28)
    expect(mails.size).to eq(1)
    run_job_on(30)
    expect(mails.size).to eq(2)
    expect(mails.last.subject).to include("is due today")
  end

  it "addresses the reader and names the book and due date" do
    borrowing = borrow
    run_job_on(27)
    expect(mails.last.to).to eq([ borrowing.reader.email ])
    expect(mails.last.body.to_s).to include(borrowing.book.title, "2026-03-31")
  end

  it "sends nothing when the book is due in four days" do
    borrow
    run_job_on(26)
    expect(mails).to be_empty
  end

  it "sends nothing for a book returned before the reminder" do
    borrow(returned_at: start + 10.days)
    run_job_on(27)
    expect(mails).to be_empty
  end

  it "sends nothing on the due date for a book returned after the first reminder" do
    borrowing = borrow
    run_job_on(27)
    borrowing.update!(returned_at: start + 28.days)
    run_job_on(30)
    expect(mails.size).to eq(1)
  end

  it "does not send a reminder again when run twice on the same day" do
    borrow
    run_job_on(27)
    run_job_on(27)
    expect(mails.size).to eq(1)
  end

  describe "catch-up" do
    it "sends the before-due reminder for a borrowing due in one day" do
      borrow
      run_job_on(29)
      expect(mails.size).to eq(1)
      expect(mails.last.subject).to include("is due on 2026-03-31")
    end

    it "sends one 'was due on' mail for a borrowing due yesterday and does not repeat it" do
      borrow
      run_job_on(31)
      run_job_on(32)
      expect(mails.size).to eq(1)
      expect(mails.last.subject).to include("was due on 2026-03-31")
    end

    it "sends only the due reminder for a borrowing due today with no earlier reminder" do
      borrow
      run_job_on(30)
      expect(mails.size).to eq(1)
      expect(mails.last.subject).to include("is due today")
    end
  end

  describe "when delivery fails" do
    let!(:first) { borrow }
    let!(:second) { borrow }

    before do
      allow(ReminderMailer).to receive(:before_due).and_call_original
      allow(ReminderMailer).to receive(:before_due).with(first).and_raise("boom")
    end

    it "still mails the other reader and retries the failed one next run" do
      expect { run_job_on(27) }.not_to raise_error
      expect(mails.map(&:to)).to eq([ [ second.reader.email ] ])
      expect(first.reload.before_due_reminder_sent_at).to be_nil

      allow(ReminderMailer).to receive(:before_due).with(first).and_call_original
      run_job_on(28)
      expect(mails.map(&:to)).to contain_exactly([ second.reader.email ], [ first.reader.email ])
    end

    it "logs the error" do
      io = StringIO.new
      allow(Rails).to receive(:logger).and_return(ActiveSupport::Logger.new(io))
      run_job_on(27)
      expect(io.string).to include("boom", first.id)
    end
  end

  it "does not mail a borrowing returned during the run" do
    a = borrow
    b = borrow
    allow(ReminderMailer).to receive(:before_due).and_wrap_original do |original, borrowing|
      other = [ a, b ].find { |x| x.id != borrowing.id }
      Borrowing.where(id: other.id).update_all(returned_at: Time.current)
      original.call(borrowing)
    end

    run_job_on(27)

    expect(mails.size).to eq(1)
  end

  context "with log delivery" do
    around do |example|
      original = ReminderMailer.delivery_method
      ReminderMailer.delivery_method = :log
      example.run
    ensure
      ReminderMailer.delivery_method = original
    end

    it "writes the reminder payload to the log" do
      borrowing = borrow
      io = StringIO.new
      allow(Rails).to receive(:logger).and_return(ActiveSupport::Logger.new(io))
      run_job_on(27)
      expect(io.string).to include("From: Library <library@example.com>", borrowing.reader.email, "is due on 2026-03-31", borrowing.book.title)
    end

    it "leaves the sent timestamp unset when logging fails, and retries next run" do
      borrowing = borrow
      allow_any_instance_of(LogDelivery).to receive(:deliver!).and_raise(IOError, "disk full")
      expect { run_job_on(27) }.not_to raise_error
      expect(borrowing.reload.before_due_reminder_sent_at).to be_nil

      allow_any_instance_of(LogDelivery).to receive(:deliver!).and_call_original
      io = StringIO.new
      allow(Rails).to receive(:logger).and_return(ActiveSupport::Logger.new(io))
      run_job_on(28)
      expect(borrowing.reload.before_due_reminder_sent_at).not_to be_nil
      expect(io.string).to include(borrowing.reader.email)
    end
  end
end
