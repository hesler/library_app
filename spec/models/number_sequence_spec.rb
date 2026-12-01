require "rails_helper"

RSpec.describe NumberSequence do
  def next_number(name = "things", first: 100_001, **options)
    described_class.next(name, first: first, **options)
  end

  it "starts at the first value as a six-digit string" do
    expect(next_number).to eq("100001")
  end

  it "pads the number to six digits" do
    expect(next_number(first: 7)).to eq("000007")
  end

  it "gives consecutive numbers" do
    expect(Array.new(3) { next_number }).to eq(%w[100001 100002 100003])
  end

  it "counts every name on its own" do
    next_number("a")
    next_number("a")

    expect(next_number("b", first: 200_001)).to eq("200001")
    expect(next_number("a")).to eq("100003")
  end

  it "keeps a single row per name" do
    3.times { next_number }

    expect(described_class.where(name: "things").pluck(:last_value)).to eq([ 100_003 ])
  end

  it "raises Exhausted above the last value and does not advance the counter" do
    next_number(first: 999_999)

    2.times do
      expect { ActiveRecord::Base.transaction { next_number(first: 999_999) } }
        .to raise_error(described_class::Exhausted)
    end
    expect(described_class.find_by!(name: "things").last_value).to eq(999_999)
  end

  it "does not advance the stored counter when called outside a transaction" do
    next_number(first: 999_999)

    expect { next_number(first: 999_999) }.to raise_error(described_class::Exhausted)
    expect(described_class.find_by!(name: "things").last_value).to eq(999_999)
  end

  it "honors a custom last value" do
    next_number(first: 10, last: 11)
    next_number(first: 10, last: 11)

    expect { ActiveRecord::Base.transaction { next_number(first: 10, last: 11) } }
      .to raise_error(described_class::Exhausted)
  end

  it "gives a number back when the surrounding transaction is rolled back" do
    next_number

    ActiveRecord::Base.transaction(requires_new: true) do
      expect(next_number).to eq("100002")
      raise ActiveRecord::Rollback
    end

    expect(next_number).to eq("100002")
  end
end
