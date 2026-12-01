class Reader < ApplicationRecord
  normalizes :email, with: ->(email) { email.strip.downcase }
  normalizes :first_name, :last_name, with: ->(name) { name.squish }

  # Assigned by the system (see NumberSequence). `||=` keeps an explicitly assigned number, which
  # only tests use; it does not advance the counter.
  before_create { self.card_number ||= NumberSequence.next("readers.card_number", first: 100_001) }
  attr_readonly :card_number

  validates :first_name, :last_name, presence: true
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, uniqueness: true

  def full_name
    [ first_name, last_name ].compact_blank.join(" ")
  end

  def as_json(options = {})
    super({ only: %i[id card_number first_name last_name email], methods: :full_name }.merge(options))
  end
end
