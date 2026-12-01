# Proposal

## Why

A book is lent for 30 days, so readers must be reminded to bring it back: three days before the due date and on the due date. Real email is not required; the library only needs the payload to be visible. This is the last behavior of the task; after it only delivery packaging remains.

## What Changes

- A daily job finds open borrowings that need a reminder and emails the reader.
- Two reminders per borrowing: three days before the due date and on the due date, each sent at most once.
- The job catches up: if it did not run on a given day, the missed reminder is sent on the next run (a "three days before" reminder only while the due date is still ahead; a "due date" reminder once the due date has arrived or passed).
- Returned books get no reminders.
- Emails are not delivered anywhere: the full payload (recipient, subject, body) is written to the application log, and mailer previews are available in development.
- The job is scheduled daily at 08:00 UTC through Solid Queue recurring tasks.

## Capabilities

### New Capabilities
- `due-reminders`: Readers are reminded by email, once each, three days before and on the due date of a borrowed book.

### Modified Capabilities
<!-- none: the borrowing behavior is unchanged; tracking columns are internal -->

## Impact

- New columns on `borrowings` that record when each reminder was sent (not exposed in the API).
- New `DueRemindersJob`, `ReminderMailer`, a log-only delivery method, entry in `config/recurring.yml`, mailer previews.
- No new gems.
- Running the scheduler in the `docker compose` setup is handled by the `docker-delivery` change.

## Out of Scope

- Real email delivery (SMTP), email templates beyond plain text, localization.
- Reminders for overdue books after the due date (one "due" reminder only).
- Reminder preferences, opt-out, retry policy beyond "try again on the next daily run".
- Docker packaging and README (`docker-delivery`).
- Authentication and authorization.
