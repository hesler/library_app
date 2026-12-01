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
end
