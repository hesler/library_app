require "rails_helper"

RSpec.describe "Book row lock in DELETE /books/:id", :concurrency do
  include ConcurrencyHelper

  let!(:book) { create(:book) }
  let!(:reader) { create(:reader) }
  let(:app) { Rack::MockRequest.new(Rails.application) }

  it "waits for a borrow holding the lock, then refuses with 409 and keeps the book" do
    # A borrow that has inserted its borrowing but not committed yet, still holding the book lock.
    borrower, release = hold_row_lock(book, "FOR UPDATE") do
      Borrowing.create!(book_id: book.id, reader: reader, borrowed_at: Time.current)
    end

    deleter = in_thread { app.delete("/books/#{book.id}") }

    expect(deleter.join(0.5)).to be_nil

    release << :go
    result_of(borrower)
    response = result_of(deleter)
    expect(response.status).to eq(409)
    expect(JSON.parse(response.body).dig("error", "code")).to eq("book_borrowed")
    expect(Book.exists?(book.id)).to be(true)
  end
end
