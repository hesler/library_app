FactoryBot.define do
  factory :reader do
    first_name { "Anna" }
    last_name { "Nowak" }
    sequence(:email) { |n| "reader#{n}@example.com" }
  end
end
