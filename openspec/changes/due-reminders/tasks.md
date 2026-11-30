# Tasks

## 1. Tracking columns

- [x] 1.1 Migration adding `before_due_reminder_sent_at` and `due_reminder_sent_at` (nullable datetime) to `borrowings`, and a partial index on `due_on` where `returned_at IS NULL`. Verify: `bin/rails db:migrate` runs, `db/schema.rb` shows the columns and index, `bin/ci` stays green.
- [x] 1.2 Scopes on `Borrowing` for the two candidate sets (before-due: open, unsent, due within the next 3 days but not today; due: open, unsent, due today or earlier), taking the date as an argument. Verify: model specs for every boundary (due in 4, 3, 1, 0 and -1 days; returned; already sent) pass, written first.

## 2. Mailer

- [x] 2.1 `ReminderMailer#before_due` and `#due` with plain-text views (reader's email, book title, due date; "due today" vs "was due on"). Verify: `spec/mailers/reminder_mailer_spec.rb` is green (recipient, subject, body).
- [x] 2.2 Log-only delivery method `:log` (registered with Action Mailer; recipient, subject and body logged at info level) used in development and production, `:test` stays in test. Verify: a spec captures the logged output for a delivered reminder, and `Rails.application.config` shows no SMTP.
- [x] 2.3 Mailer previews for both reminders under `spec/mailers/previews/`, added to `preview_paths`, built from unsaved records. Verify: with the dev server running, `/rails/mailers` lists both previews and each renders (check with `curl`).

## 3. Job and schedule

- [x] 3.1 `DueRemindersJob`: per-borrowing lock, re-check, deliver, set the timestamp; failure of one borrowing is logged and does not stop the others. Verify: `spec/jobs/due_reminders_job_spec.rb` covers day 27/28/30 flow, due in 4 days, returned before and after the first reminder, running twice, catch-up (due in 1 day, due yesterday, due today with no earlier reminder) and a failing delivery (the other reader is still mailed, the failed one is retried next run). Use `travel_to`.
- [x] 3.2 Add the daily 08:00 UTC entry to `config/recurring.yml`. Verify: a spec loads the recurring config and asserts the entry's class and schedule.

## 4. Docs and wrap-up

- [x] 4.1 Update `docs/architecture.md` (tracking columns, selection rules, delivery semantics, how to run the job by hand). Verify: the document matches the implementation.
- [x] 4.2 Run the full suite and linters. Verify: `bin/ci` passes.
