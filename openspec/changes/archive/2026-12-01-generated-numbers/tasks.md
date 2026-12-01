# Tasks

## 1. Counter and migration

- [x] 1.1 Migration `AddNumberSequences` (reversible): table `number_sequences` (UUID key, unique `name`, `last_value`), check constraint on `books.serial_number`, counters initialised to `GREATEST(first - 1, max existing)`. Verify on a scratch database with the OLD schema (`git show origin/main:db/schema.rb`, own `TEST_DB_SUFFIX`) holding books and readers with numbers such as `000123`, `200005`, `123456`: migrate, check both counters (books: 200005 when the largest is 200005 or 200000 when all are lower; readers likewise), roll back and migrate again, then try an invalid `serial_number` row (`12345`) and see the migration stop with the old schema intact; regenerated `db/schema.rb` matches the committed one.
- [x] 1.2 `NumberSequence.next` with `Exhausted`. Verify (written first, red before): specs for the first value, consecutive values, independent names, a value above `last` raises and does not advance the counter (also outside a transaction); `Exhausted` is rendered as 503 `numbers_exhausted` with request specs for books and readers, a rolled-back transaction gives its number back (non-transactional spec group or `requires_new` transactions, whichever is reliable), output is a six-digit string.

## 2. Models

- [x] 2.1 `Book` and `Reader`: `before_create` assignment, `attr_readonly`, no validation for the number (uniqueness validation stays for the reader's email). Update the factories (no numbers). Verify (written first): model specs that a created record gets `200001`/`100001` on an empty database and consecutive numbers after, an explicitly assigned number is kept (test-only path), the number cannot be changed on update, and the unique indexes still reject duplicates at the database level; the `books` check constraint rejects an invalid value inserted around the model.

## 3. API

- [x] 3.1 Controllers: strong params without the numbers, remove the `RecordNotUnique` handling from `BooksController`, reduce `ReadersController` to the email case (remove the index-name map and `unique_violation_field`). Update all request, service, borrowing and concurrency specs that sent or relied on explicit numbers (about 60 lines; specs needing an order assign the number directly). Verify (written first): request specs for every scenario of the two deltas (assigned and increasing numbers, deleted number not reused, client-supplied number ignored, missing title/author, missing names/email, email taken), and the whole suite passes.
- [x] 3.2 Concurrency spec: several threads create books and several create readers at once through the existing helper; numbers are all different and consecutive. Verify: it passes 20 times in a row, and goes red when the upsert is replaced by a naive `MAX(...) + 1` (temporary edit in a worktree or restored afterwards).

## 4. Seeds, docs and delivery check

- [x] 4.1 Seeds by natural key without numbers; README (examples without numbers on create, how numbers are assigned, capacity limit) and `docs/architecture.md` (`number_sequences`); IMP-002 marked done in `docs/improvements.md`. Verify: seeds spec (3 readers, 5 books, idempotent, numbers `100001`-`100003` and `200001`-`200005` on an empty database).
- [x] 4.2 Docker, both paths, for real (Docker is available): (a) existing volume: start the old image (`origin/main`, project `-p libnum`), create a book and a reader with explicit numbers through the old API (`200006` and `100077`), then start this branch on the same volume: the migration runs, `POST /books` gives `200007`, `POST /readers` gives `100078`, demo data not duplicated; (b) fresh start: demo numbers unchanged, every README command touched works as written (create without numbers, a number in the body is ignored), then `docker compose down -v`. Verify: commands and outputs in the report.
- [x] 4.3 Run the full suite and linters from a fresh test database. Verify: `bin/ci` passes and the CI `docker` job stays green.
