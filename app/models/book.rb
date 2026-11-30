class Book < ApplicationRecord
  validates :serial_number, format: { with: /\A\d{6}\z/ }, uniqueness: true
  validates :title, :author, presence: true

  # Derived, not stored. The borrowing change will check for an open borrowing.
  def status
    "available"
  end

  def as_json(options = {})
    super({ only: %i[id serial_number title author], methods: :status }.merge(options))
  end
end
