# Tasks

## 1. Job without `public_send`

- [ ] 1.1 Refactor `DueRemindersJob` as designed: explicit lambdas for candidates and mail, one private helper for lock, re-check, delivery, timestamp and per-borrowing rescue. Verify: the existing `spec/jobs/due_reminders_job_spec.rb` passes unchanged (no edits to its examples), `git grep -n "public_send\|\.send(" app` finds nothing, and `bin/brakeman` reports no warnings.

## 2. Schedule

- [ ] 2.1 Change the `due_reminders` entry to `schedule: every day at 8am UTC` and rewrite `spec/config/recurring_spec.rb` as designed (entry exists, class resolves, explicit UTC zone, real next run times). Verify: the spec passes, and goes red when `UTC` is removed from the YAML and when the class name is misspelled (temporary edits, restored afterwards). Also confirm Solid Queue accepts the new schedule: `Fugit.parse("every day at 8am UTC")` is a `Fugit::Cron` (Solid Queue requires that) and, in the running compose stack, `SolidQueue::RecurringTask` still lists `due_reminders` after a rebuild.

## 3. Sender

- [ ] 3.1 `ApplicationMailer` default `from: "Library <library@example.com>"` and a `From:` line in `LogDelivery` output. Verify (written first): mailer spec asserts the sender of both reminders, the log delivery spec asserts the `From:` line, a header-injection example covers the sender line too, and the job spec's "writes the reminder payload to the log" example sees the sender.
- [ ] 3.2 Update the README log-delivery sentence and the `docs/architecture.md` mailer line to mention the sender, and check the README reminder example output still matches (`docker compose logs web` shows `From:`). Verify: run the README reminder commands against the stack (Docker is available) and compare.

## 4. Wrap-up

- [ ] 4.1 Run the full suite and linters, from a fresh test database. Verify: `bin/ci` passes; the CI `docker` job also stays green on the pull request.
