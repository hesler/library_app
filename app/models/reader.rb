class Reader < ApplicationRecord
  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :card_number, format: { with: /\A\d{6}\z/ }, uniqueness: true
  validates :full_name, presence: true
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, uniqueness: true

  def as_json(options = {})
    super({ only: %i[id card_number full_name email] }.merge(options))
  end
end
