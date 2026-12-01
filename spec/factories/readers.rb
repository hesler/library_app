FactoryBot.define do
  factory :reader do
    sequence(:card_number) { |n| format("%06d", n) }
    first_name { "Anna" }
    last_name { "Nowak" }
    sequence(:email) { |n| "reader#{n}@example.com" }
  end
end
