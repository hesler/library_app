# Emails readers three days before and on the due date. Delivery is at-least-once:
# the sent timestamp is saved after delivery, so a crash in between may send a duplicate.
class DueRemindersJob < ApplicationJob
  def perform
    today = Date.current
    remind(:needing_before_due_reminder, :before_due, :before_due_reminder_sent_at, today)
    remind(:needing_due_reminder, :due, :due_reminder_sent_at, today)
  end

  private

  def remind(scope, mail, sent_column, today)
    Borrowing.public_send(scope, today).find_each do |candidate|
      candidate.with_lock do
        # with_lock reloads the row: skip it if it was returned or reminded meanwhile.
        next unless Borrowing.public_send(scope, today).exists?(candidate.id)

        # Delivery happens while the row lock is held. That is harmless with local log
        # delivery; real SMTP would call for a claim-then-send pattern instead.
        ReminderMailer.public_send(mail, candidate).deliver_now
        candidate.update!(sent_column => Time.current)
      end
    rescue StandardError => e
      Rails.logger.error("DueRemindersJob: #{mail} reminder failed for borrowing #{candidate.id}: #{e.class}: #{e.message}")
    end
  end
end
