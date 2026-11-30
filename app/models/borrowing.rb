class Borrowing < ApplicationRecord
  LOAN_PERIOD = 30.days

  belongs_to :book
  belongs_to :reader

  before_create :set_due_on

  scope :open, -> { where(returned_at: nil) }

  def as_json(options = {})
    super({ only: %i[id borrowed_at due_on returned_at], include: { reader: { only: %i[id card_number full_name email] } } }.merge(options))
  end

  private

  def set_due_on
    self.due_on ||= borrowed_at.to_date + LOAN_PERIOD.in_days.to_i if borrowed_at
  end
end
