require "rails_helper"

RSpec.describe BookSerializer do
  it "has a null current_borrowing and no history by default for an available book" do
    book = create(:book)
    json = described_class.new(book).as_json

    expect(json.keys).to eq(%w[id serial_number title author status current_borrowing])
    expect(json).to include("status" => "available", "current_borrowing" => nil)
  end

  it "shows the current borrowing with the reader summary (no email)" do
    borrowing = create(:borrowing)
    reader = borrowing.reader
    json = described_class.new(borrowing.book.reload).as_json

    expect(json["status"]).to eq("borrowed")
    expect(json["current_borrowing"].keys).to eq(%w[borrowed_at due_on reader])
    expect(json["current_borrowing"]).to eq(
      "borrowed_at" => borrowing.borrowed_at.as_json,
      "due_on" => borrowing.due_on.as_json,
      "reader" => { "id" => reader.id, "card_number" => reader.card_number, "first_name" => reader.first_name,
                    "last_name" => reader.last_name, "full_name" => reader.full_name }
    )
  end

  it "includes the history newest first with the full reader when asked for details" do
    book = create(:book)
    old = create(:borrowing, :returned, book: book, borrowed_at: 10.days.ago)
    current = create(:borrowing, book: book, borrowed_at: 1.day.ago)

    json = described_class.new(book.reload, history: true).as_json

    expect(json.keys.last).to eq("borrowings")
    expect(json["borrowings"].pluck("id")).to eq([ current.id, old.id ])
    expect(json["borrowings"].first["reader"]).to include("email" => current.reader.email)
  end

  it "has an empty history for a book never borrowed" do
    expect(described_class.new(create(:book), history: true).as_json["borrowings"]).to eq([])
  end
end
