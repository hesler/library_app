# Design

## Context

`books-crud` is delivered: UUID keys, the JSON error format (`ApplicationController#render_error`, handlers for 400/404/422), and the convention that unique-index races are handled in the controller. See `proposal.md` for scope. `db/seeds.rb` is still the Rails placeholder.

## Goals / Non-Goals

**Goals:**
- Same shape and conventions as `Book`: one model, one controller, no new abstractions.
- Uniqueness and format enforced by the model and by the database.

**Non-Goals:**
- Shared concerns between `Book` and `Reader`; two small models do not justify one.

## Decisions

- **Model `Reader`**, table `readers`: UUID primary key, `card_number` string, `full_name` string, `email` string, all `null: false`, timestamps. Unique indexes on `card_number` and `email`. Check constraint `card_number ~ '^[0-9]{6}$'` (a new table, so it costs nothing now; `books` keeps its backlog entry IMP-002).
- **Validations:** `card_number` format `/\A\d{6}\z/` and uniqueness; `full_name` presence; `email` format `URI::MailTo::EMAIL_REGEXP` and uniqueness.
  *Alternative:* a third-party email validator gem. Rejected: the stdlib regexp is enough for this task.
- **Email normalization:** `normalizes :email, with: ->(email) { email.strip.downcase }` (Rails 7.1+). Because stored values are always lowercase, the plain unique index and plain uniqueness validation are case-insensitive without a `lower(email)` expression index or `case_sensitive: false`.
- **`ReadersController`** with `index` (ordered by `card_number`), `show`, `create` (201). `params.expect(reader: [:card_number, :full_name, :email])`, so a client-supplied `id` is dropped. Routes: `resources :readers, only: %i[index show create]`.
- **Unique-index race:** `RecordNotUnique` is rescued in `ReadersController` and rendered as 422 `validation_failed`. Two unique indexes exist, so the field is derived from the violated index name (`index_readers_on_card_number` → `card_number`, `index_readers_on_email` → `email`, found in `error.cause.diag.constraint_name` or the message), not hardcoded as in `BooksController`.
- **JSON shape:** `Reader#as_json` limited to `id, card_number, full_name, email`.
- **Seeds (`db/seeds.rb`):** `find_or_create_by!` keyed on `card_number` (readers) and `serial_number` (books): 3 readers and 5 books with distinctive titles. Idempotent by construction; no `delete_all`.
- **Backlog:** update IMP-002 to say the card number part is done in this change.

## Risks / Trade-offs

- [The email regexp accepts some odd but technically valid addresses] → acceptable; mail delivery is simulated here.
- [Deriving the field from the constraint name couples the handler to index names] → names follow Rails defaults and are covered by a request spec per index.
- [Seeds are part of this change although the books are not readers] → they live in one file and the readers spec states the demo-data behavior; no better place.
