# Testing

## Kinds of tests

| What | Where | Notes |
|---|---|---|
| Models | `spec/models/` | Validations, scopes, associations |
| Services | `spec/services/` | With the database |
| Jobs and mailers | `spec/jobs/`, `spec/mailers/` | Use `ActiveJob::TestHelper` / `travel_to` for dates |
| Requests | `spec/requests/` | Main API tests: status, JSON body, side effects |
| Seeds | `spec/db/` | Idempotency and validity of `db/seeds.rb` |
| Concurrency | `spec/concurrency/` | Real row locks across threads; tagged `:concurrency`, non-transactional |

## Rules

- TDD: red test, minimal code, refactor.
- A test describes behavior ("when the book is already borrowed it returns 409"), not implementation.
- Every OpenSpec scenario has at least one test.
- Keep FactoryBot factories small and minimal; case-specific data belongs in the test.
- A test does not depend on order or on global state; freeze time with `travel_to` instead of using the real clock.
- No `sleep`.
- Concurrency specs (`spec/concurrency/`) need real contention, so they follow their own rules:
  - the group sets `self.use_transactional_tests = false` and an `after` hook deletes `Borrowing`, `Book` and `Reader` rows (children first), leaving the tables empty for the transactional specs;
  - each thread uses its own connection (`ActiveRecord::Base.connection_pool.with_connection`), and an example starts at most 4 worker threads (the pool has 5 connections, the main thread holds one);
  - positive assertions use `Queue` hand-offs, never `sleep`; "blocked while the lock is held" is `thread.join(0.5)` returning `nil`, followed by a positive check that the thread finishes after release;
  - a `Timeout` around each example turns a deadlock into a failure;
  - when adding a lock, check the spec has teeth: remove the lock temporarily and confirm the spec fails.
