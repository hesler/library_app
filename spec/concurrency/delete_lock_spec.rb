require "rails_helper"
require "timeout"

# Non-transactional on purpose, see borrow_return_lock_spec.rb.
RSpec.describe "Book row lock in DELETE /books/:id", :concurrency do
  self.use_transactional_tests = false

  let!(:book) { create(:book) }
  let!(:reader) { create(:reader) }
  let(:app) { Rack::MockRequest.new(Rails.application) }

  around do |example|
    Timeout.timeout(20) { example.run }
  end

  after do
    # Let any thread still holding a lock finish first, otherwise the deletes below would wait on it.
    releases.each { |release| release << :go }
    threads.each do |thread|
      thread.join(5)
    rescue StandardError
      nil # a thread's own failure is already reported by the example that used it
    end
    Borrowing.delete_all
    Book.delete_all
    Reader.delete_all
  end

  let(:threads) { [] }
  let(:releases) { [] }

  def in_thread(&block)
    thread = Thread.new do
      Thread.current.report_on_exception = false
      ActiveRecord::Base.connection_pool.with_connection(&block)
    end
    threads << thread
    thread
  end

  def request(verb, path, **opts)
    in_thread { app.public_send(verb, path, **opts) }
  end

  it "waits for a borrow holding the lock, then refuses with 409 and keeps the book" do
    inserted = Queue.new
    release = Queue.new.tap { |queue| releases << queue }
    borrower = in_thread do
      locked = Book.find(book.id)
      locked.with_lock do
        locked.borrowings.create!(reader: reader, borrowed_at: Time.current)
        inserted << :inserted
        release.pop
      end
    end
    inserted.pop

    deleter = request(:delete, "/books/#{book.id}")

    expect(deleter.join(0.5)).to be_nil

    release << :go
    borrower.join
    response = deleter.value
    expect(response.status).to eq(409)
    expect(JSON.parse(response.body).dig("error", "code")).to eq("book_borrowed")
    expect(Book.exists?(book.id)).to be(true)
  end

  it "makes a borrow after a completed delete return 404" do
    expect(request(:delete, "/books/#{book.id}").value.status).to eq(204)

    response = request(:post, "/books/#{book.id}/borrow",
                       params: { card_number: reader.card_number }.to_json,
                       "CONTENT_TYPE" => "application/json").value

    expect(response.status).to eq(404)
  end
end
