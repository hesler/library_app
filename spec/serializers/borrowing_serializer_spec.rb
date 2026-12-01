require "rails_helper"

RSpec.describe BorrowingSerializer do
  it "contains the borrowing data and the full reader" do
    travel_to Time.utc(2026, 1, 1, 12) do
      borrowing = create(:borrowing)
      json = described_class.new(borrowing).as_json

      expect(json.keys).to eq(%w[id borrowed_at due_on returned_at reader])
      expect(json).to include(
        "id" => borrowing.id,
        "borrowed_at" => borrowing.borrowed_at.as_json,
        "due_on" => Date.new(2026, 1, 31).as_json,
        "returned_at" => nil,
        "reader" => ReaderSerializer.new(borrowing.reader).as_json
      )
      expect(json["reader"]).to have_key("email")
    end
  end
end
