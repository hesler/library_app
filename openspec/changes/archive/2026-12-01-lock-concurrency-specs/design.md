# Design

## Context

`Books::Borrow` and `Books::Return` run inside `@book.with_lock`, and `BooksController#destroy` does the same. `with_lock` is `transaction { lock!; yield }`: `lock!` reloads the row with `SELECT ... FOR UPDATE` and the lock lasts until the transaction ends. Specs currently use `use_transactional_fixtures = true`, so every example runs in one transaction on one connection and row locks between "requests" never conflict. See `proposal.md` for scope.

## Goals / Non-Goals

**Goals:**
- Specs that fail if a `with_lock` is removed or moved out of the transaction.
- Deterministic: no `sleep` to make something happen, no dependence on thread scheduling for a pass.

**Non-Goals:**
- Reproducing production load or proving freedom from all races.

## Decisions

- **Location and tagging:** `spec/concurrency/`, files `borrow_return_lock_spec.rb` and `delete_lock_spec.rb`, group metadata `:concurrency`. Part of the default suite and CI (a few seconds).
- **No transactional tests in these groups:** the helper sets `self.use_transactional_tests = false` so that data is visible to other connections. Hooks delete `Borrowing`, `Book` and `Reader` rows (children first) before and after each example, leaving the tables empty for the transactional groups that assume an empty database. The `after` hook runs even if an example fails.
- **One connection per thread:** each thread wraps its work in `ActiveRecord::Base.connection_pool.with_connection`. The default pool size is 5 and the main thread holds one connection, so at most 4 worker threads per example.
- **Synchronization with queues, not sleeps:**
  - Positive assertions use `Queue` hand-offs. Example: thread A enters `with_lock`, pushes `:held` and blocks on `release.pop`; the main thread waits for `:held`.
  - "Blocked while the lock is held" is asserted with a bounded `thread.join(0.5)` that must return `nil`. This negative check can only pass spuriously (a slow thread), never fail spuriously, so it cannot make the suite flaky; the positive follow-up (the thread finishes after release) proves the wait was real.
  - Bounded waits and `lock_timeout` on worker connections turn a deadlock into a failure instead of a hung CI job.
- **What goes through which layer:** borrow and return call the service objects directly (that is where the lock lives). The delete race goes through `Rack::MockRequest.new(Rails.application)` in each thread, because the lock and the guard live in `BooksController#destroy`; this also covers the 409 mapping.
- **Holder lock mode:** the thread that holds the lock for the borrow example takes `FOR NO KEY UPDATE` (what a plain `UPDATE` of the row takes), not `FOR UPDATE`. Inserting a borrowing takes `FOR KEY SHARE` on the book through the foreign key, and that conflicts with `FOR UPDATE`, so with a `with_lock` holder the borrow would wait even without its own `with_lock` and the example could not tell. `FOR NO KEY UPDATE` conflicts with the `FOR UPDATE` of `with_lock` but not with the insert.
- **Shared helper and bounded waits:** common setup lives in `spec/support/concurrency_helper.rb` (included by both files): `before` empties the tables, `after` releases holders, joins with a bound, kills stragglers and empties the tables in an `ensure`. There is no global `Timeout` (it would also cut the cleanup); instead hand-offs and joins are bounded, a dead worker's error is surfaced, and worker connections set `lock_timeout` so a deadlock becomes an error. The worker count is `min(pool size - 1, 4)`.
- **Database isolation:** these specs commit data and clear whole tables, so two rspec processes on one test database corrupt each other. `config/database.yml` reads `TEST_DB_SUFFIX` (empty by default, so CI is unchanged); parallel runs, such as reviewers, use their own suffix. Documented in `docs/testing.md` and `AGENTS.md`.
- **Teeth check is part of the work:** as a verification step (not committed), remove `with_lock` from `Borrow`, `Return` and `destroy` one at a time and confirm the matching specs go red, then restore.
- **Stability check:** run `bin/rspec spec/concurrency` 20 times in a row locally without a failure.

## Risks / Trade-offs

- [Non-transactional specs can leave data behind if the process is killed] → the `after` hook plus the tables being emptied by the next example's `before`; documented in `docs/testing.md`.
- [Timing-based negative assertion] → can only be too lenient, never flaky (see above); the teeth check proves it fails when the lock is removed.
- [Connection pool exhaustion] → cap at 4 workers; a deadlock surfaces through `lock_timeout`.
- [Slightly slower suite] → a few seconds, accepted.
