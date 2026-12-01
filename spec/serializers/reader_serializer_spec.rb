require "rails_helper"

RSpec.describe ReaderSerializer do
  it "exposes id, card_number, the name fields, email and full_name in this order" do
    reader = create(:reader)
    json = described_class.new(reader).as_json

    expect(json.keys).to eq(%w[id card_number first_name last_name email full_name])
    expect(json).to include("id" => reader.id, "email" => reader.email, "full_name" => "Anna Nowak")
  end
end
