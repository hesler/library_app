class Borrowing < ApplicationRecord
  LOAN_PERIOD = 30.days
  REMINDER_DAYS_BEFORE = 3

  belongs_to :book
  belongs_to :reader

  validates :borrowed_at, presence: true

  before_validation :set_due_on, on: :create

  scope :open, -> { where(returned_at: nil) }
  # Due within the next REMINDER_DAYS_BEFORE days, but not yet today.
  scope :needing_before_due_reminder, lambda { |today|
    open.where(before_due_reminder_sent_at: nil).where(due_on: (today + 1)..(today + REMINDER_DAYS_BEFORE))
  }
  # Due today or already past.
  scope :needing_due_reminder, ->(today) { open.where(due_reminder_sent_at: nil).where(due_on: ..today) }

  def as_json(options = {})
    super({ only: %i[id borrowed_at due_on returned_at], include: { reader: { only: %i[id card_number first_name last_name email], methods: :full_name } } }.merge(options))
  end

  private

  def set_due_on
    self.due_on ||= (borrowed_at + LOAN_PERIOD).to_date if borrowed_at
  end
end
