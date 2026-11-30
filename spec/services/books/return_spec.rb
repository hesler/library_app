require "rails_helper"

RSpec.describe Books::Return do
  let(:book) { create(:book) }

  it "sets returned_at and makes the book available" do
    borrowing = create(:borrowing, book: book)

    travel_to Time.utc(2026, 3, 5, 9) do
      result = described_class.call(book: book)

      expect(result).to eq(borrowing)
      expect(result.returned_at).to eq(Time.current)
    end
    expect(book.reload.status).to eq("available")
  end

  it "raises NotBorrowed for an available book" do
    expect { described_class.call(book: book) }.to raise_error(Books::NotBorrowed)
  end

  it "raises NotBorrowed when returning twice" do
    create(:borrowing, book: book)
    described_class.call(book: book)

    expect { described_class.call(book: book) }.to raise_error(Books::NotBorrowed)
  end
end
