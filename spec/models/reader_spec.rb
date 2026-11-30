require "rails_helper"

RSpec.describe Reader do
  it "has a valid factory" do
    expect(build(:reader)).to be_valid
  end

  it "gets a UUID id" do
    expect(create(:reader).id).to match(/\A\h{8}-\h{4}-\h{4}-\h{4}-\h{12}\z/)
  end

  describe "card_number" do
    it "accepts six digits with leading zeros" do
      expect(build(:reader, card_number: "000123")).to be_valid
    end

    [ "12345", "1234567", "12a456", "", nil ].each do |value|
      it "rejects #{value.inspect}" do
        reader = build(:reader, card_number: value)

        expect(reader).not_to be_valid
        expect(reader.errors[:card_number]).not_to be_empty
      end
    end

    it "must be unique" do
      create(:reader, card_number: "000123")
      reader = build(:reader, card_number: "000123")

      expect(reader).not_to be_valid
      expect(reader.errors[:card_number]).to include("has already been taken")
    end

    it "is unique in the database too" do
      create(:reader, card_number: "000123")

      expect { build(:reader, card_number: "000123").save!(validate: false) }
        .to raise_error(ActiveRecord::RecordNotUnique, /index_readers_on_card_number/)
    end

    it "must have six digits in the database too" do
      expect { build(:reader, card_number: "12a456").save!(validate: false) }
        .to raise_error(ActiveRecord::StatementInvalid, /readers_card_number_format/)
    end
  end

  describe "full_name" do
    it "is required" do
      [ nil, " " ].each do |value|
        reader = build(:reader, full_name: value)

        expect(reader).not_to be_valid
        expect(reader.errors[:full_name]).not_to be_empty
      end
    end
  end

  describe "email" do
    it "accepts a valid address" do
      expect(build(:reader, email: "anna@example.com")).to be_valid
    end

    [ "not-an-email", "", " ", nil ].each do |value|
      it "rejects #{value.inspect}" do
        reader = build(:reader, email: value)

        expect(reader).not_to be_valid
        expect(reader.errors[:email]).not_to be_empty
      end
    end

    it "is trimmed and lowercased" do
      expect(build(:reader, email: "  Anna@Example.COM ").email).to eq("anna@example.com")
    end

    it "must be unique regardless of case" do
      create(:reader, email: "anna@example.com")
      reader = build(:reader, email: "ANNA@example.com")

      expect(reader).not_to be_valid
      expect(reader.errors[:email]).to include("has already been taken")
    end

    it "is unique in the database too" do
      create(:reader, email: "anna@example.com")

      expect { build(:reader, email: "anna@example.com").save!(validate: false) }
        .to raise_error(ActiveRecord::RecordNotUnique, /index_readers_on_email/)
    end
  end

  describe "#as_json" do
    it "exposes only id, card_number, full_name and email" do
      reader = create(:reader)

      expect(reader.as_json.keys).to contain_exactly("id", "card_number", "full_name", "email")
    end
  end
end
