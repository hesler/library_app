# Testing

## Kinds of tests

| What | Where | Notes |
|---|---|---|
| Models | `spec/models/` | Validations, scopes, associations |
| Services | `spec/services/` | With the database |
| Jobs and mailers | `spec/jobs/`, `spec/mailers/` | Use `ActiveJob::TestHelper` / `travel_to` for dates |
| Requests | `spec/requests/` | Main API tests: status, JSON body, side effects |
| Seeds | `spec/db/` | Idempotency and validity of `db/seeds.rb` |
| Concurrency | `spec/concurrency/` | Real row locks across threads; non-transactional; tagged `:concurrency` only for ad-hoc filtering (`bin/rspec --tag concurrency`) |

## Rules

- TDD: red test, minimal code, refactor.
- A test describes behavior ("when the book is already borrowed it returns 409"), not implementation.
- Every OpenSpec scenario has at least one test.
- Keep FactoryBot factories small and minimal; case-specific data belongs in the test.
- A test does not depend on order or on global state; freeze time with `travel_to` instead of using the real clock.
- No `sleep`.
- Concurrency specs (`spec/concurrency/`) need real contention, so they commit data and follow their own rules (shared setup in `spec/support/concurrency_helper.rb`):
  - the group includes `ConcurrencyHelper`, which sets `self.use_transactional_tests = false`, empties `Borrowing`, `Book`, `Reader` (children first) and `NumberSequence` (so numbering restarts) in a `before` hook, and in an `after` hook releases the lock holders, joins the threads with a bound, kills stragglers and empties the tables again, so the transactional specs find an empty database;
  - never run two rspec processes against the same test database: these specs commit rows and clear whole tables. Parallel runs (for example several reviewers) each use their own database: `TEST_DB_SUFFIX=_x RAILS_ENV=test bin/rails db:create db:schema:load && TEST_DB_SUFFIX=_x bin/rspec`, then `TEST_DB_SUFFIX=_x RAILS_ENV=test bin/rails db:drop`;
  - each thread uses its own connection (`in_thread`), and an example starts at most 4 workers (pool size minus the main thread's connection);
  - positive assertions use `Queue` hand-offs, never `sleep`; "blocked while the lock is held" is `thread.join(0.5)` returning `nil`, followed by a positive check that the thread finishes after release;
  - waits are bounded and worker connections set `lock_timeout`, so a deadlock fails the example instead of hanging it;
  - a holder that must not block the borrowing insert itself takes `FOR NO KEY UPDATE` (see `design.md` of `lock-concurrency-specs`);
  - when adding a lock, check the spec has teeth: remove the lock temporarily and confirm the spec fails.
