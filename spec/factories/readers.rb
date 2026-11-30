FactoryBot.define do
  factory :reader do
    sequence(:card_number) { |n| format("%06d", n) }
    full_name { "Anna Nowak" }
    sequence(:email) { |n| "reader#{n}@example.com" }
  end
end
