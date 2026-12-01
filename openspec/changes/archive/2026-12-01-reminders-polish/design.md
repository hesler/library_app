# Design

## Context

`DueRemindersJob#remind(scope, mail, sent_column, today)` calls `Borrowing.public_send(scope, today)` (twice: candidates and the re-check under the lock) and `ReminderMailer.public_send(mail, candidate)`, and writes the timestamp with `update!(sent_column => ...)`. `config/recurring.yml` has `schedule: every day at 8am`. `ApplicationMailer` still has the generator's `default from: "from@example.com"`, and `LogDelivery` logs To, Subject and Body only. See `proposal.md` for the motivation.

Verified while preparing this change: `Fugit.parse("every day at 8am")` reads the hour in the process time zone (07:00 UTC on a machine set to Warsaw); Solid Queue applies `SolidQueue.time_zone` (initialised from `config.time_zone`, here `Etc/UTC`) to schedules without a zone. So production runs at 08:00 UTC, but only through that default.

## Goals / Non-Goals

**Goals:**
- No `send`-style dispatch in the job; every call site greppable.
- A schedule that states its own zone, and a spec that proves the run time itself.

**Non-Goals:**
- A configurable sender; any change to the selection or catch-up rules.

## Decisions

- **Job without `public_send`.** One private helper takes the sent-timestamp column, a lambda returning the candidate relation and a lambda building the mail, and does what `remind` does today (`find_each`, `with_lock`, re-check with the same relation, `deliver_now`, set the timestamp, rescue and log per borrowing). `perform` calls it twice with explicit lambdas:
  `-> { Borrowing.needing_before_due_reminder(today) }` with `->(b) { ReminderMailer.before_due(b) }` and `:before_due_reminder_sent_at`, and the same for the due reminder. The timestamp is still written with `update!(column => Time.current)`; a hash with a variable key is plain Ruby, not dispatch. The error log keeps naming the kind of reminder (`before_due` / `due`).
  *Alternative:* two near-identical methods without a helper. Rejected: duplicates the lock and re-check logic, which is exactly the part that must not drift.
- **Schedule with an explicit zone.** `every day at 8am UTC`. Independent of `config.time_zone` and of the process zone.
- **Config spec** (replaces the two current examples): the `due_reminders` entry exists under `production`; its `class` resolves to a job class (`"DueRemindersJob".safe_constantize`); `Fugit.parse(schedule)` is a cron with an explicit `UTC` zone; from a fixed instant before 08:00 UTC the next run is 08:00 UTC the same day, and from just after 08:00 it is 08:00 the next day. To prove the spec has teeth, `UTC` is removed from the YAML as a verification step and the spec must go red.
  Not testable here: instantiating `SolidQueue::RecurringTask`, because its tables live in the queue schema that the test environment does not load; hence Fugit directly.
- **Sender.** `ApplicationMailer` default `from: "Library <library@example.com>"` (a reserved example domain, so nothing real is addressed). `LogDelivery` logs a `From:` line, cleaned like the other headers. The README sentence and `docs/architecture.md` line about the log payload gain "sender".

## Risks / Trade-offs

- [Lambdas are slightly more indirect than `public_send`] → they are plain Ruby the reader can follow and grep; behavior is pinned by the unchanged job specs (13 examples).
- [A literal sender address in code] → acceptable for a demo; making it configurable is out of scope and noted.
- [The spec delta changes the logged format (adds a line)] → anything reading the log by hand sees one extra header line; no consumers exist.
