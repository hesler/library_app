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

  %i[first_name last_name].each do |name|
    describe name.to_s do
      it "is required" do
        [ nil, " " ].each do |value|
          reader = build(:reader, name => value)

          expect(reader).not_to be_valid
          expect(reader.errors[name]).not_to be_empty
        end
      end

      it "is trimmed and has inner whitespace collapsed" do
        expect(build(:reader, name => "  Anna   Maria ")[name]).to eq("Anna Maria")
      end
    end
  end

  describe "#full_name" do
    it "joins the first and last name" do
      expect(build(:reader, first_name: "Anna", last_name: "Nowak").full_name).to eq("Anna Nowak")
    end

    it "has no stray spaces when a part is nil or blank" do
      expect(build(:reader, first_name: nil, last_name: "Nowak").full_name).to eq("Nowak")
      expect(build(:reader, first_name: "Anna", last_name: " ").full_name).to eq("Anna")
      expect(build(:reader, first_name: nil, last_name: nil).full_name).to eq("")
    end

    it "is not a column" do
      expect(Reader.column_names).not_to include("full_name")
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
    it "exposes id, card_number, the name fields and email" do
      reader = create(:reader)

      expect(reader.as_json.keys)
        .to contain_exactly("id", "card_number", "first_name", "last_name", "full_name", "email")
      expect(reader.as_json["full_name"]).to eq("Anna Nowak")
    end
  end
end
