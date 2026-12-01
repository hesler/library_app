class Book < ApplicationRecord
  has_many :borrowings, dependent: nil
  has_one :current_borrowing, -> { open }, class_name: "Borrowing", inverse_of: :book

  # Assigned by the system (see NumberSequence). `||=` keeps an explicitly assigned number, which
  # only tests use; it does not advance the counter.
  before_create { self.serial_number ||= NumberSequence.next("books.serial_number", first: 200_001) }
  attr_readonly :serial_number

  validates :title, :author, presence: true

  # Derived, not stored, so it cannot drift from the borrowing records.
  def status
    current_borrowing ? "borrowed" : "available"
  end

  # Pass `history: true` for the details view (full borrowing history, newest first).
  def as_json(options = {})
    options = options.dup
    history = options.delete(:history)
    json = super({ only: %i[id serial_number title author], methods: :status }.merge(options))
    json["current_borrowing"] = current_borrowing_json
    json["borrowings"] = borrowings_history.as_json if history
    json
  end

  private

  def current_borrowing_json
    return unless current_borrowing

    reader = current_borrowing.reader
    {
      "borrowed_at" => current_borrowing.borrowed_at.as_json,
      "due_on" => current_borrowing.due_on.as_json,
      "reader" => reader.as_json(only: %i[id card_number first_name last_name], methods: :full_name)
    }
  end

  def borrowings_history
    borrowings.includes(:reader).order(borrowed_at: :desc)
  end
end
