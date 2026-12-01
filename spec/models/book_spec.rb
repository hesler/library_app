require "rails_helper"

RSpec.describe Book do
  it "has a valid factory" do
    expect(build(:book)).to be_valid
  end

  it "gets a UUID id" do
    expect(create(:book).id).to match(/\A\h{8}-\h{4}-\h{4}-\h{4}-\h{12}\z/)
  end

  describe "serial_number" do
    it "accepts six digits with leading zeros" do
      expect(build(:book, serial_number: "000123")).to be_valid
    end

    [ "12345", "1234567", "12a456", "", nil ].each do |value|
      it "rejects #{value.inspect}" do
        book = build(:book, serial_number: value)

        expect(book).not_to be_valid
        expect(book.errors[:serial_number]).not_to be_empty
      end
    end

    it "must be unique" do
      create(:book, serial_number: "000123")
      book = build(:book, serial_number: "000123")

      expect(book).not_to be_valid
      expect(book.errors[:serial_number]).to include("has already been taken")
    end

    it "is unique in the database too" do
      create(:book, serial_number: "000123")

      expect { build(:book, serial_number: "000123").save!(validate: false) }
        .to raise_error(ActiveRecord::RecordNotUnique)
    end
  end

  %i[title author].each do |field|
    it "requires #{field}" do
      [ nil, " " ].each do |value|
        book = build(:book, field => value)

        expect(book).not_to be_valid
        expect(book.errors[field]).not_to be_empty
      end
    end
  end

  describe "#status" do
    it "is available without an open borrowing" do
      book = create(:book)
      create(:borrowing, :returned, book: book)

      expect(book.status).to eq("available")
    end

    it "is borrowed with an open borrowing" do
      book = create(:book)
      create(:borrowing, book: book)

      expect(book.reload.status).to eq("borrowed")
    end
  end

  describe "#as_json" do
    it "has a null current_borrowing and no history by default for an available book" do
      json = create(:book).as_json

      expect(json).to include("status" => "available", "current_borrowing" => nil)
      expect(json).not_to have_key("borrowings")
    end

    it "shows the current borrowing with the reader" do
      borrowing = create(:borrowing)
      reader = borrowing.reader

      expect(borrowing.book.reload.as_json["current_borrowing"]).to eq(
        "borrowed_at" => borrowing.borrowed_at.as_json,
        "due_on" => borrowing.due_on.as_json,
        "reader" => { "id" => reader.id, "card_number" => reader.card_number, "first_name" => reader.first_name,
                      "last_name" => reader.last_name, "full_name" => reader.full_name }
      )
    end

    it "includes the history newest first when asked for details" do
      book = create(:book)
      old = create(:borrowing, :returned, book: book, borrowed_at: 10.days.ago)
      current = create(:borrowing, book: book, borrowed_at: 1.day.ago)

      history = book.reload.as_json(history: true)["borrowings"]

      expect(history.pluck("id")).to eq([ current.id, old.id ])
      expect(history.first["reader"]).to include("email" => current.reader.email)
    end

    it "has an empty history for a book never borrowed" do
      expect(create(:book).as_json(history: true)["borrowings"]).to eq([])
    end
  end
end
