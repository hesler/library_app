require "rails_helper"

RSpec.describe "Number assignment under concurrency", :concurrency do
  include ConcurrencyHelper

  it "gives concurrently created books different, consecutive serial numbers" do
    results = run_in_parallel { Book.create!(title: "Dune", author: "Frank Herbert").serial_number }

    expect(results).to all(be_a(String))
    expected = Array.new(workers) { |i| format("%06d", 200_001 + i) }
    expect(results.sort).to eq(expected)
    expect(Book.pluck(:serial_number).sort).to eq(expected)
    expect(NumberSequence.find_by!(name: "books.serial_number").last_value).to eq(200_000 + workers)
  end

  it "gives concurrently created readers different, consecutive card numbers" do
    results = run_in_parallel do
      Reader.create!(first_name: "Anna", last_name: "Nowak", email: "#{SecureRandom.hex(6)}@example.test").card_number
    end

    expect(results).to all(be_a(String))
    expected = Array.new(workers) { |i| format("%06d", 100_001 + i) }
    expect(results.sort).to eq(expected)
    expect(Reader.pluck(:card_number).sort).to eq(expected)
    expect(NumberSequence.find_by!(name: "readers.card_number").last_value).to eq(100_000 + workers)
  end

  it "keeps both counters independent when books and readers are created at once" do
    results = run_in_parallel do
      Book.create!(title: "Dune", author: "Frank Herbert").serial_number
      Reader.create!(first_name: "Anna", last_name: "Nowak", email: "#{SecureRandom.hex(6)}@example.test").card_number
    end

    expect(results).to all(be_a(String))
    expect(Book.pluck(:serial_number).sort).to eq(Array.new(workers) { |i| format("%06d", 200_001 + i) })
    expect(Reader.pluck(:card_number).sort).to eq(Array.new(workers) { |i| format("%06d", 100_001 + i) })
  end
end
