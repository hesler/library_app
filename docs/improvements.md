# Improvements backlog

Ideas that came up during delivery but are deliberately outside the current scope. Each entry can become an OpenSpec change later: run `openspec-propose` and reference the entry ID. When it ships, set `Status: done` and add the PR link.

How entries get here: during `/deliver`, review findings that are not fixed in the PR (minor/nit, or out of scope) are added to this file in the same PR.

## Entry format

```markdown
## IMP-NNN: <short title>
- Status: open | done (<PR link>) | dropped (<reason>)
- Source: <change or review where it came up>
- Why: <problem or risk>
- Idea: <proposed solution>
- Touches: <capability>
- Size: S | M | L
```

## Entries

## IMP-001: Paginate `GET /books` and `GET /readers`
- Status: open
- Source: `books-crud`, `readers`, review-quality (minor)
- Why: the book and reader lists are unbounded, so a large catalog or reader base produces a huge response and loads every row into memory.
- Idea: `page` / `per_page` params with a maximum cap (or keyset pagination on `serial_number` / `card_number`); describe it in the `books` and `readers` specs.
- Touches: books, readers
- Size: S

## IMP-002: Database check constraint for the serial number format
- Status: done (generated-numbers change)
- Source: `books-crud`, review-quality (minor)
- Why: the six-digit format is validated only in the model, so `insert_all` or `update_column` can store invalid values.
- Idea: `check_constraint "serial_number ~ '^[0-9]{6}$'"` in a migration. The reader card number constraint was done in the `readers` change; the books `serial_number` constraint came with the `generated-numbers` change, which also made the system assign both numbers.
- Touches: books, readers, number_sequences
- Size: S

## IMP-003: Length limits for title and author
- Status: open
- Source: `books-crud`, review-quality (minor)
- Why: a huge payload can be stored as a title or author.
- Idea: `length: { maximum: ... }` validation (and a matching spec scenario with a 422).
- Touches: books
- Size: S

## IMP-004: Self-healing number counters
- Status: open
- Source: `generated-numbers`, review-quality
- Why: a lost or lowered counter makes every creation fail until someone repairs it.
- Idea: make `NumberSequence.next` raise `last_value` to the current maximum of the target column when it finds a collision or a lower value, or add a rake task.
- Touches: books, readers
- Size: S

## IMP-005: Request-level check that a book's current reader has no email
- Status: open
- Source: `json-serializers`, review
- Why: the serializer spec guards the shape, but nothing at request level guards the controller wiring (a controller using the wrong serializer would expose the email).
- Idea: assert that `current_borrowing.reader` has no `email` in the `GET /books` and `GET /books/:id` request specs. Not added in `json-serializers`, where `spec/requests` must stay unchanged.
- Touches: books
- Size: S
