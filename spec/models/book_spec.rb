require "rails_helper"

RSpec.describe Book do
  it "has a valid factory" do
    expect(build(:book)).to be_valid
  end

  it "gets a UUID id" do
    expect(create(:book).id).to match(/\A\h{8}-\h{4}-\h{4}-\h{4}-\h{12}\z/)
  end

  describe "serial_number" do
    it "is assigned on create, starting at 200001 and increasing" do
      numbers = Array.new(3) { create(:book).serial_number }

      expect(numbers).to eq(%w[200001 200002 200003])
    end

    it "is not reused after the book is deleted" do
      create(:book)
      last = create(:book)
      last.destroy!

      expect(create(:book).serial_number).to eq("200003")
    end

    it "keeps an explicitly assigned number (test-only path) without advancing the counter" do
      expect(create(:book, serial_number: "000123").serial_number).to eq("000123")
      expect(create(:book).serial_number).to eq("200001")
    end

    it "cannot be changed on update" do
      book = create(:book)

      expect { book.update!(serial_number: "999999") }.to raise_error(ActiveRecord::ReadonlyAttributeError)
      expect(book.reload.serial_number).to eq("200001")
    end

    it "is unique in the database" do
      create(:book, serial_number: "000123")

      expect { create(:book, serial_number: "000123") }.to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "must have six digits in the database" do
      expect { create(:book, serial_number: "12a456") }
        .to raise_error(ActiveRecord::StatementInvalid, /books_serial_number_format/)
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
