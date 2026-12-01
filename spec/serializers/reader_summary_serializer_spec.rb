require "rails_helper"

RSpec.describe ReaderSummarySerializer do
  it "exposes the reader without the email" do
    reader = create(:reader)
    json = described_class.new(reader).as_json

    expect(json.keys).to eq(%w[id card_number first_name last_name full_name])
    expect(json["full_name"]).to eq("Anna Nowak")
  end
end
