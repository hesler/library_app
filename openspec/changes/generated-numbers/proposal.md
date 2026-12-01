# Proposal

## Why

Staff currently type a book's serial number and a reader's card number. They are identifiers the library hands out, not data the person at the desk should invent: a typo or a duplicate has to be rejected, the format has to be validated in the model and in the database, and two requests that pick the same number race on the unique index (which is why `BooksController` and `ReadersController` carry special handling for `RecordNotUnique`). Letting the system assign the numbers removes the input, the validations and that handling, and makes uniqueness true by construction.

## What Changes

- `POST /books` takes only `title` and `author`; the system assigns the six-digit `serial_number` (increasing from `200001`).
- `POST /readers` takes only `first_name`, `last_name` and `email`; the system assigns the six-digit `card_number` (increasing from `100001`).
- Numbers are never reused, not even after a delete, are immutable, and a number sent by the client is ignored.
- Assignment is race-free: concurrent creations get different numbers. A creation that is rolled back does not use up a number.
- No model validation for the two numbers any more (uniqueness stays enforced by the unique indexes). The only uniqueness validation left is the reader's email.
- The special `RecordNotUnique` handling for numbers disappears from both controllers.
- Books get the six-digit check constraint that readers already have (closes backlog item IMP-002).
- Seeds stop choosing numbers and become idempotent by natural key.
- New table `number_sequences` and a migration that starts the counters above any existing number, so existing databases (and Docker volumes) keep working.

## Capabilities

### New Capabilities
<!-- none -->

### Modified Capabilities
- `books`: adding a book no longer takes a serial number; the system assigns it (the old "Add a book" requirement is replaced).
- `readers`: registering a reader no longer takes a card number; the system assigns it (the old "Register a reader" requirement is replaced by "Card numbers are assigned by the system" and "Register a reader by name and email").

## Impact

- `Book`, `Reader`, a new small `NumberSequence` class, `BooksController`, `ReadersController`, `db/seeds.rb`, factories and about 60 spec lines, README (examples and limitations), `docs/architecture.md`, `docs/improvements.md`.
- New table `number_sequences` and a check constraint on `books`; no new gems.
- Breaking request format for `POST /books` and `POST /readers` (a number in the body is ignored), acceptable because the API has no clients yet.

## Out of Scope

- A different numbering scheme (random, check digits, prefixes), changing the start values.
- Allowing staff to override a number.
- Pagination (IMP-001), name length limits (IMP-003).
- Moving JSON out of the models (the `json-serializers` change).
