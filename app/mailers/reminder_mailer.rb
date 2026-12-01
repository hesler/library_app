class ReminderMailer < ApplicationMailer
  def before_due(borrowing)
    @borrowing = borrowing
    mail to: borrowing.reader.email,
         subject: "Reminder: \"#{borrowing.book.title}\" is due on #{borrowing.due_on}"
  end

  def due(borrowing)
    @borrowing = borrowing
    @due_today = borrowing.due_on == Date.current
    status_phrase = @due_today ? "is due today" : "was due on #{borrowing.due_on}"
    mail to: borrowing.reader.email, subject: "\"#{borrowing.book.title}\" #{status_phrase}"
  end
end
