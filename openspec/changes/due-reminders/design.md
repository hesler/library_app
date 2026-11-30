# Design

## Context

`Borrowing` has `due_on` (a UTC date), `returned_at` and a partial index on open borrowings per book. Solid Queue and `config/recurring.yml` exist (production section only). `ActionMailer` is loaded but unused; there is no built-in `:logger` delivery method. See `proposal.md` for scope.

## Goals / Non-Goals

**Goals:**
- Exactly-once reminders in normal operation, and no mass duplicate sending when the job is re-run.
- Robust against a missed run (catch-up, as agreed).
- Reminder payload visible in the log and in mailer previews.

**Non-Goals:**
- Retry framework, notification preferences, real SMTP.

## Decisions

- **Tracking columns on `borrowings`:** `before_due_reminder_sent_at` and `due_reminder_sent_at` (datetime, nullable). Chosen over a separate `reminders` table: two fixed reminder kinds, one row per borrowing, trivial queries. A partial index on `(due_on) WHERE returned_at IS NULL` serves the daily query.
- **Selection (today = `Date.current`, UTC):**
  - "before due" candidates: open, `before_due_reminder_sent_at IS NULL`, `due_on > today` and `due_on <= today + 3`.
  - "due" candidates: open, `due_reminder_sent_at IS NULL`, `due_on <= today`.
  A borrowing due today therefore only gets the due reminder; one that never got the before reminder while still upcoming gets it once on the next run.
- **`DueRemindersJob`** (`app/jobs`): runs both selections with `find_each`, and for each borrowing: `with_lock`, re-check that it is still open and unsent, deliver, then set the sent timestamp, all in one transaction. A returned borrowing is thus never reminded even if returned during the run. Each borrowing is wrapped in `rescue StandardError`: log the error and continue; the timestamp stays unset, so the next daily run retries.
- **Delivery semantics:** at-least-once. If the process dies between delivering and saving the timestamp the reader may get a duplicate; acceptable for a reminder and noted in the README.
- **`ReminderMailer`** (`app/mailers`): `before_due(borrowing)` and `due(borrowing)`, plain-text views, `to` is the reader's email, `from` from `ApplicationMailer`. Mails are delivered with `deliver_now` inside the (already background) job. The due mail says "due today" when `due_on` is today and "was due on <date>" when it is in the past.
- **Visibility:** a tiny custom delivery method `:log` (class registered with `ActionMailer::Base.add_delivery_method`) writes `To`, `Subject` and body to `Rails.logger` at info level. It is the delivery method in development and production; the test environment keeps `:test`. Mailer previews live in `spec/mailers/previews/` (added to `preview_paths`) and build unsaved records, so they need no database data.
  *Alternative:* `:file` delivery. Rejected: the task asks for the payload in the log or previews, and a log line is visible with `docker compose logs`.
- **Schedule:** `config/recurring.yml` entry `due_reminders` with `class: DueRemindersJob`, `schedule: every day at 8am` (UTC). It sits under `production` (where Solid Queue runs the scheduler). In development, run it by hand: `bin/rails runner "DueRemindersJob.perform_now"`. Running the scheduler inside `docker compose up` is a task of `docker-delivery`.
- **Time in tests:** `travel_to`; job specs cover the day arithmetic with explicit dates.

## Risks / Trade-offs

- [Duplicate email if the process dies between delivery and save] → accepted, documented.
- [A long outage sends an overdue "was due on" reminder late] → acceptable; sent once.
- [Scheduler is not running in development] → documented manual command; the spec only requires the schedule when the scheduler runs.
- [Per-record transactions and locks in a loop] → fine for a library's scale; the query is index-backed and selective.
