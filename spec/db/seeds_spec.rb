require "rails_helper"

RSpec.describe "db/seeds.rb" do
  def seed
    Rails.application.load_seed
  end

  context "when the database is empty" do
    it "creates 3 valid readers and at least 3 valid books" do
      seed

      expect(Reader.count).to eq(3)
      expect(Book.count).to be >= 3
      expect(Reader.order(:card_number).pluck(:card_number)).to eq(%w[100001 100002 100003])
      expect(Book.order(:serial_number).pluck(:serial_number)).to eq(%w[200001 200002 200003 200004 200005])
      expect(Reader.all).to all(be_valid)
      expect(Book.all).to all(be_valid)
    end
  end

  context "when seeds were already loaded" do
    it "does not change counts or raise" do
      seed
      expect { seed }.not_to change { [ Reader.count, Book.count ] }
      expect(Reader.count).to eq(3)
      expect(Book.count).to eq(5)
    end
  end
end
