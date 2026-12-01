# Proposal

## Why

Three loose ends in the reminder feature came out of the code review:

1. `DueRemindersJob` picks its scope, mailer action and timestamp column through `public_send` with symbols. It works and is safe (the symbols are literals), but it hides the call sites from `grep` and from Brakeman and is harder to read than plain method calls.
2. The schedule `every day at 8am` has no time zone. Fugit reads such a schedule in the zone of the process; the app only gets UTC because Solid Queue fills in `SolidQueue.time_zone`, which defaults to the app's time zone. The spec for it checks that indirect setting instead of the schedule itself, and the first check merely repeats the YAML.
3. Reminder emails are sent from the Rails template address `from@example.com`, and the log does not show a sender at all.

## What Changes

- `DueRemindersJob` calls the scopes and the mailer actions directly, with one shared private helper for the lock, re-check, delivery and timestamp. Behavior and the existing job specs do not change.
- `config/recurring.yml`: `schedule: every day at 8am UTC`, so the zone is part of the schedule. The config spec computes the real next run times with Fugit and checks 08:00 UTC, that the zone is explicit, and that the job class exists.
- Reminders are sent from `Library <library@example.com>`, and the log payload includes the sender.

## Capabilities

### New Capabilities
<!-- none -->

### Modified Capabilities
- `due-reminders`: reminders have a defined sender, and the logged payload includes it.

## Impact

- `DueRemindersJob`, `ApplicationMailer`, `LogDelivery`, `config/recurring.yml`, `spec/config/recurring_spec.rb`, job and mailer specs, README and `docs/architecture.md` (one sentence each).
- No schema change, no new gems, no change to when or to whom reminders are sent.

## Out of Scope

- A configurable sender (environment variable or credentials); the address is a constant for the demo.
- Real email delivery, templates beyond plain text.
- Changing the catch-up rules or the scopes themselves.
