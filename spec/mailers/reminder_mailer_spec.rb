require "rails_helper"

RSpec.describe ReminderMailer do
  let(:reader) { build(:reader, email: "anna@example.com") }
  let(:book) { build(:book, title: "Dune") }

  def borrowing_due(date)
    build(:borrowing, reader: reader, book: book, due_on: date)
  end

  describe "#before_due" do
    it "is addressed to the reader and names the book and due date" do
      mail = described_class.before_due(borrowing_due(Date.new(2026, 3, 13)))

      expect(mail.to).to eq([ "anna@example.com" ])
      expect(mail[:from].decoded).to eq("Library <library@example.com>")
      expect(mail.subject).to eq("Reminder: \"Dune\" is due on 2026-03-13")
      expect(mail.body.encoded).to include("Dune", "2026-03-13")
    end
  end

  describe "#due" do
    it "says the book is due today" do
      travel_to Time.utc(2026, 3, 13, 8) do
        mail = described_class.due(borrowing_due(Date.new(2026, 3, 13)))

        expect(mail.to).to eq([ "anna@example.com" ])
        expect(mail[:from].decoded).to eq("Library <library@example.com>")
        expect(mail.subject).to eq("\"Dune\" is due today")
        expect(mail.body.encoded).to include("Dune", "due today")
      end
    end

    it "says when the book was due if the date has passed" do
      travel_to Time.utc(2026, 3, 14, 8) do
        mail = described_class.due(borrowing_due(Date.new(2026, 3, 13)))

        expect(mail.subject).to eq("\"Dune\" was due on 2026-03-13")
        expect(mail.body.encoded).to include("was due on 2026-03-13")
      end
    end
  end
end
