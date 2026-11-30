FactoryBot.define do
  factory :book do
    sequence(:serial_number) { |n| format("%06d", n) }
    title { "Dune" }
    author { "Frank Herbert" }
  end
end
