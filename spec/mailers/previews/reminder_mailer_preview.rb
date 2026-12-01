# Previews at /rails/mailers/reminder_mailer. Records are built, not saved.
class ReminderMailerPreview < ActionMailer::Preview
  def before_due
    ReminderMailer.before_due(borrowing(due_on: Date.current + 3))
  end

  def due
    ReminderMailer.due(borrowing(due_on: Date.current))
  end

  private

  def borrowing(due_on:)
    Borrowing.new(
      reader: Reader.new(first_name: "Anna", last_name: "Nowak", email: "anna@example.com"),
      book: Book.new(title: "Dune"),
      borrowed_at: Time.current,
      due_on: due_on
    )
  end
end
