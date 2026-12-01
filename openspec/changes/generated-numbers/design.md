# Design

## Context

`serial_number` and `card_number` are client-supplied strings with a format validation, a uniqueness validation and a unique index; readers also have a six-digit check constraint, books do not (IMP-002). Both controllers rescue `RecordNotUnique` (books with a hard-coded field, readers through an index-name map). Seeds set the numbers explicitly. See `proposal.md`.

**Why not PostgreSQL sequences.** The natural tool is a sequence used as the column default. It does not fit this project: `db/schema.rb` does not store standalone sequences and drops `IDENTITY` columns together with their start value (checked on a scratch database with this Rails version). CI and a fresh `docker compose up` build the database from `schema.rb`, so a default that calls `nextval('...')` would fail on a sequence that was never created. The alternative, `structure.sql`, trades that for a dependency on matching `pg_dump`/`psql` versions between a developer machine, CI and the image, a risk to the one hard delivery criterion. A counter table is an ordinary table, so it round-trips through `schema.rb`.

## Goals / Non-Goals

**Goals:**
- Uniqueness by construction; no validation, input or error handling for the numbers.
- Works from `schema.rb` and from a migrated existing database.

**Non-Goals:**
- Gapless numbering across deletes; reusing numbers.

## Decisions

- **Table `number_sequences`:** UUID primary key (project convention), `name` string NOT NULL with a unique index, `last_value` integer NOT NULL. One row per counter: `books.serial_number`, `readers.card_number`.
- **`NumberSequence.next(name, first:, last: 999_999)`** returns the next number as a six-digit string, with one atomic statement:
  `INSERT INTO number_sequences (id, name, last_value) VALUES (gen_random_uuid(), $name, $first) ON CONFLICT (name) DO UPDATE SET last_value = number_sequences.last_value + 1 RETURNING last_value`.
  The first call creates the row at `first`; later calls increment it. A value above `last` raises `NumberSequence::Exhausted`. The upsert and the check run in `transaction(requires_new: true)`, so the counter does not advance even when called outside another transaction. `ApplicationController` maps `Exhausted` to `503` with code `numbers_exhausted` and a generic message (the detail is logged); nothing is created. Verified on a scratch database before this change: 20 parallel callers received 20 different consecutive numbers, and a rolled-back call did not consume a number.
- **Models:** `Book` and `Reader` assign the number in `before_create` (`self.serial_number ||= NumberSequence.next("books.serial_number", first: 200_001)`, readers `first: 100_001`), declare it `attr_readonly`, and have no validation for it. The `||=` keeps an explicitly assigned value, which tests use to build specific data; the API never can, because strong params no longer permit it. An explicit value does not advance the counter, so it is a test-only escape hatch and is documented as such.
- **Concurrency note:** the upsert row-locks the counter until the creating transaction ends, so creations of the same kind queue briefly behind each other. At this scale that is invisible, and it is what makes the numbering consecutive.
- **Controllers:** strong params drop `serial_number` and `card_number`. `BooksController` loses its `RecordNotUnique` rescue. `ReadersController` keeps one for the email index only (any other violated index is re-raised), and loses the index-name map and `unique_violation_field` (the card-number index cannot be hit by a client any more); a comment says why.
- **Migration `AddNumberSequences`** (reversible): create the table; add the check constraint `serial_number ~ '^[0-9]{6}$'` to `books` (fails loudly if an invalid row exists, which the old model validation made impossible through the API); initialise both counters to `GREATEST(first - 1, MAX(existing number as integer))` so the next number is always above everything that exists. `down` drops the constraint and the table.
- **Seeds:** `Reader.find_or_create_by!(email:)` and `Book.find_or_create_by!(title:, author:)`, without numbers. On a fresh database the demo data gets `100001`-`100003` and `200001`-`200005` in order, so the README examples stay valid; on an existing database nothing is created twice.
- **Tests:** unit specs for `NumberSequence` (first value, increments, separate names, exhaustion, rollback gives the number back); model specs; request specs for the scenarios; a concurrency spec with the existing non-transactional helper (several threads creating books and readers get different, consecutive numbers). Factories stop setting numbers; specs that need a specific order assign the number directly.
- **Docs:** README examples and limitations, `docs/architecture.md` (the table and that `number_sequences` is the only table without its own domain meaning), `docs/improvements.md` IMP-002 marked done.

## Risks / Trade-offs

- [Capacity: about 800 000 books and 900 000 readers] → creation is refused with 503 `numbers_exhausted` beyond that; stated in the README.
- [Someone empties `number_sequences`] → numbering would restart and creations would fail on the unique index, never silently duplicate; the table is part of every backup and README/architecture say not to truncate it.
- [Explicit assignment bypasses the counter] → test-only, documented; the API cannot do it.
- [Creations of one kind serialize on a row lock] → negligible at this scale, and it buys consecutive numbering.
- [A numbering scheme that is not in the PostgreSQL toolbox] → one small class with a documented reason (see Context) instead of a schema-format change.
