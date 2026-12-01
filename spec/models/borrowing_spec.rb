require "rails_helper"

RSpec.describe Borrowing do
  it "has a valid factory" do
    expect(build(:borrowing)).to be_valid
    expect(build(:borrowing, :returned)).to be_valid
  end

  it "belongs to a book and a reader" do
    borrowing = create(:borrowing)

    expect(borrowing.book).to be_a(Book)
    expect(borrowing.reader).to be_a(Reader)
  end

  it "sets due_on 30 days after borrowed_at" do
    borrowing = create(:borrowing, borrowed_at: Time.utc(2026, 1, 15, 23, 30))

    expect(borrowing.due_on).to eq(Date.new(2026, 2, 14))
  end

  it "requires borrowed_at" do
    borrowing = build(:borrowing, borrowed_at: nil)

    expect(borrowing).not_to be_valid
    expect(borrowing.errors[:borrowed_at]).to be_present
  end

  describe ".open" do
    it "returns only borrowings that are not returned" do
      open = create(:borrowing)
      create(:borrowing, :returned)

      expect(described_class.open).to contain_exactly(open)
    end
  end

  describe "reminder scopes" do
    let(:today) { Date.new(2026, 3, 10) }

    def borrowing_due_in(days, **attrs)
      create(:borrowing, due_on: today + days, **attrs)
    end

    describe ".needing_before_due_reminder" do
      it "returns open unsent borrowings due in 1 to 3 days" do
        due_in3 = borrowing_due_in(3)
        due_in1 = borrowing_due_in(1)
        borrowing_due_in(4)
        borrowing_due_in(0)
        borrowing_due_in(-1)

        expect(described_class.needing_before_due_reminder(today)).to contain_exactly(due_in3, due_in1)
      end

      it "skips returned and already reminded borrowings" do
        borrowing_due_in(2, returned_at: Time.current)
        borrowing_due_in(2, before_due_reminder_sent_at: Time.current)

        expect(described_class.needing_before_due_reminder(today)).to be_empty
      end
    end

    describe ".needing_due_reminder" do
      it "returns open unsent borrowings due today or earlier" do
        due_today = borrowing_due_in(0)
        overdue = borrowing_due_in(-1)
        borrowing_due_in(1)

        expect(described_class.needing_due_reminder(today)).to contain_exactly(due_today, overdue)
      end

      it "skips returned and already reminded borrowings" do
        borrowing_due_in(0, returned_at: Time.current)
        borrowing_due_in(0, due_reminder_sent_at: Time.current)

        expect(described_class.needing_due_reminder(today)).to be_empty
      end
    end
  end

  describe "one open borrowing per book" do
    it "is enforced by the database" do
      book = create(:book)
      create(:borrowing, book: book)

      expect { build(:borrowing, book: book, due_on: Date.current).save!(validate: false) }
        .to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "allows a new borrowing after the previous one is returned" do
      book = create(:book)
      create(:borrowing, :returned, book: book)

      expect(build(:borrowing, book: book).save).to be(true)
    end
  end

  it "is removed together with its book" do
    borrowing = create(:borrowing, :returned)

    expect { borrowing.book.destroy! }.to change(described_class, :count).by(-1)
  end

  describe "#as_json" do
    it "contains the borrowing data and the reader" do
      travel_to Time.utc(2026, 1, 1, 12) do
        borrowing = create(:borrowing)
        json = borrowing.as_json

        expect(json).to eq(
          "id" => borrowing.id,
          "borrowed_at" => borrowing.borrowed_at.as_json,
          "due_on" => Date.new(2026, 1, 31).as_json,
          "returned_at" => nil,
          "reader" => borrowing.reader.as_json
        )
        expect(json["reader"].keys).to contain_exactly("id", "card_number", "first_name", "last_name", "full_name", "email")
      end
    end
  end
end
