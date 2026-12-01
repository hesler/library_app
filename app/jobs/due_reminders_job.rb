# Emails readers three days before and on the due date. Delivery is at-least-once:
# the sent timestamp is saved after delivery, so a crash in between may send a duplicate.
class DueRemindersJob < ApplicationJob
  def perform
    today = Date.current
    remind(:before_due, :before_due_reminder_sent_at,
           candidates: -> { Borrowing.needing_before_due_reminder(today) },
           mail: ->(borrowing) { ReminderMailer.before_due(borrowing) })
    remind(:due, :due_reminder_sent_at,
           candidates: -> { Borrowing.needing_due_reminder(today) },
           mail: ->(borrowing) { ReminderMailer.due(borrowing) })
  end

  private

  def remind(kind, sent_column, candidates:, mail:)
    candidates.call.find_each do |candidate|
      candidate.with_lock do
        # with_lock reloads the row: skip it if it was returned or reminded meanwhile.
        next unless candidates.call.exists?(candidate.id)

        # Delivery happens while the row lock is held. That is harmless with local log
        # delivery; real SMTP would call for a claim-then-send pattern instead.
        mail.call(candidate).deliver_now
        candidate.update!(sent_column => Time.current)
      end
    rescue StandardError => e
      Rails.logger.error("DueRemindersJob: #{kind} reminder failed for borrowing #{candidate.id}: #{e.class}: #{e.message}")
    end
  end
end
