# Proposal

## Why

Borrow, return and delete rely on a row lock on the book (`with_lock`) so that concurrent requests behave: one borrower wins, a double return fails cleanly, and a delete cannot interleave with a borrow. The lock was verified once by hand (parallel `curl` requests and a throwaway thread script), but no automated test exercises it. The existing "lost race" service spec only tests the fallback, the partial unique index, by stubbing the pre-check. Request specs run inside one test transaction on one connection, so locks never contend there. Removing `with_lock` today would not fail a single test.

## What Changes

- Add multi-threaded specs, each thread on its own database connection, that exercise the real lock:
  - a held lock makes a concurrent borrow wait until it is released;
  - the lock is released when the block raises;
  - parallel borrows of one book give exactly one success;
  - parallel returns of one borrowed book give exactly one success;
  - delete versus borrow in both orders: delete waits and then refuses (409) when the borrow holds the lock, and a borrow after a completed delete gets 404.
- Document how to write such specs in `docs/testing.md`.
- Prove that the specs have teeth: with each `with_lock` removed in turn, the relevant specs fail.

## Capabilities

### New Capabilities
<!-- none -->

### Modified Capabilities
<!-- none: tests only, no behavior change (the change declares skip_specs) -->

## Impact

- New files under `spec/concurrency/`; a short addition to `docs/testing.md`.
- No application code, schema or API change. No new gems.
- Suite time grows by a few seconds.

## Out of Scope

- Changing the locking strategy (optimistic locking, advisory locks, claim-then-send).
- Concurrency tests for the reminder job's own lock (candidate for a later change).
- Load or performance testing.
