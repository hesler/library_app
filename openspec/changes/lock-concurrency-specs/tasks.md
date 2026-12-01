# Tasks

## 1. Borrow and return

- [x] 1.1 Create `spec/concurrency/borrow_return_lock_spec.rb` with the shared helper (non-transactional setup, per-thread connections, cleanup hooks, bounded waits). First example: while a thread holds a `FOR NO KEY UPDATE` lock on a book, a concurrent `Books::Borrow` does not finish (`join(0.5)` is nil), and it finishes and succeeds after the lock is released. Verify: the example passes, and fails when `with_lock` is removed from `Books::Borrow` (temporary edit, restored afterwards).
- [x] 1.2 Add examples: the lock is free again after `Books::Borrow` raises `AlreadyBorrowed` inside it (the next return proceeds); 4 parallel `Books::Borrow` calls on one available book give exactly one success and the rest `Books::AlreadyBorrowed`, with exactly one open borrowing; 4 parallel `Books::Return` calls on one borrowed book give exactly one success and the rest `Books::NotBorrowed`. Verify: they pass, and the parallel-return example fails when `with_lock` is removed from `Books::Return`.

## 2. Delete versus borrow

- [x] 2.1 Create `spec/concurrency/delete_lock_spec.rb` using `Rack::MockRequest` per thread. Examples: with a borrow holding the book lock (borrowing inserted, not yet committed), `DELETE /books/:id` waits and, once the borrow commits, returns 409 `book_borrowed` and the book still exists. Verify: it passes and fails when `with_lock` is removed from `BooksController#destroy`.

## 3. Stability and docs

- [x] 3.1 Run `bin/rspec spec/concurrency` 20 times in a row, and the whole suite from a fresh test database (`RAILS_ENV=test bin/rails db:drop db:create db:schema:load`). Verify: no failures, no leftover rows (`Book.count`, `Reader.count`, `Borrowing.count` are zero afterwards).
- [x] 3.2 Add a "Concurrency" row and a short rule to `docs/testing.md` (non-transactional group, own cleanup, per-thread connections, queue hand-offs, at most 4 workers, no sleep-based positives). Verify: the text matches the specs.
- [x] 3.3 Run the full suite and linters. Verify: `bin/ci` passes.

## 4. Review round 1

- [x] 4.1 Reproduce the shared-database flakiness with two parallel rspec processes, then isolate with `TEST_DB_SUFFIX` in `config/database.yml`; document it in `docs/testing.md`, `AGENTS.md` and the review agents. Verify: 4 processes with distinct suffixes pass 10 rounds in a row.
- [x] 4.2 Extract `spec/support/concurrency_helper.rb` with before/after cleanup, bounded waits, `lock_timeout` and a pool-derived worker count; drop the sequential 404 example. Verify: teeth check, 30 consecutive runs, full suite from a fresh database with several seeds, `bin/ci`.
