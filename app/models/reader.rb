class Reader < ApplicationRecord
  normalizes :email, with: ->(email) { email.strip.downcase }
  normalizes :first_name, :last_name, with: ->(name) { name.squish }

  validates :card_number, format: { with: /\A\d{6}\z/ }, uniqueness: true
  validates :first_name, :last_name, presence: true
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, uniqueness: true

  def full_name
    [ first_name, last_name ].compact_blank.join(" ")
  end

  def as_json(options = {})
    super({ only: %i[id card_number first_name last_name email], methods: :full_name }.merge(options))
  end
end
