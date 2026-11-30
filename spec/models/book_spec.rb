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
    it "is available" do
      expect(build(:book).status).to eq("available")
    end
  end
end
