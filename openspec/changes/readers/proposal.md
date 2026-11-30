# Proposal

## Why

Borrowing needs to know who borrows a book, and the reminder emails need an address. This change adds readers, the people who borrow books, and the demo data that lets a reviewer exercise the whole API right after `docker compose up`. It follows `books-crud` and precedes `borrowing`.

## What Changes

- Add the `Reader` entity: UUID `id`, unique six-digit `card_number` (string), `full_name`, unique `email`.
- `POST /readers` registers a reader.
- `GET /readers` lists readers ordered by card number.
- `GET /readers/:id` returns one reader.
- Email is normalized (trimmed, lowercased) before validation, so uniqueness is case-insensitive.
- Add a database check constraint for the six-digit format of `card_number` (the `books` equivalent stays in the backlog as IMP-002; the entry is updated to say so).
- Add idempotent seed data: 3 readers and a few books.

## Capabilities

### New Capabilities
- `readers`: Staff register readers and look them up; readers are identified by a library card number and an email address.

### Modified Capabilities
<!-- none -->

## Impact

- Touches the `readers` capability; seed data also creates books (existing `books` capability, no requirement change).
- New table `readers` (UUID primary key), new `ReadersController`, `db/seeds.rb`.
- Reuses the JSON error format from the `books` spec. No new gems.
- `borrowing` will look a reader up by `card_number` when a book is borrowed; no endpoint for that lookup is added here.

## Out of Scope

- Updating or deleting readers.
- Borrowing, borrowing history, reminders (separate changes).
- Pagination, search, filtering.
- Authentication and authorization.
- Docker packaging and README (`docker-delivery`).
