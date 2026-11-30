require "rails_helper"

RSpec.describe Books::Borrow do
  let(:book) { create(:book) }
  let(:reader) { create(:reader) }

  it "creates an open borrowing due 30 days later" do
    travel_to Time.utc(2026, 3, 1, 10) do
      borrowing = described_class.call(book: book, card_number: reader.card_number)

      expect(borrowing).to be_persisted
      expect(borrowing).to have_attributes(book: book, reader: reader, returned_at: nil,
                                           borrowed_at: Time.current, due_on: Date.new(2026, 3, 31))
      expect(book.reload.status).to eq("borrowed")
    end
  end

  it "raises AlreadyBorrowed when the book is borrowed and keeps the existing borrowing" do
    existing = create(:borrowing, book: book)

    expect { described_class.call(book: book, card_number: reader.card_number) }
      .to raise_error(Books::AlreadyBorrowed)
    expect(book.borrowings).to contain_exactly(existing)
  end

  it "raises ReaderNotFound for an unknown card number and leaves the book available" do
    expect { described_class.call(book: book, card_number: "999999") }
      .to raise_error(Books::ReaderNotFound)
    expect(book.reload.status).to eq("available")
  end

  it "allows borrowing again after a return" do
    create(:borrowing, :returned, book: book)

    described_class.call(book: book, card_number: reader.card_number)

    expect(book.borrowings.count).to eq(2)
  end

  it "raises AlreadyBorrowed when the pre-check is stale and the index rejects the insert" do
    create(:borrowing, book: book)
    allow(book).to receive(:current_borrowing).and_return(nil)

    expect { described_class.call(book: book, card_number: reader.card_number) }
      .to raise_error(Books::AlreadyBorrowed)
  end
end
