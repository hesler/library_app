# Design

## Context

Fresh Rails 8.1 API app, PostgreSQL, no models yet. Layout and error format are fixed by `docs/architecture.md`. See `proposal.md` for scope.

## Goals / Non-Goals

**Goals:**
- Smallest idiomatic implementation: one model, one controller, one place that renders errors.
- Data rules enforced by both the model and the database.

**Non-Goals:**
- Serializer gems, API versioning, pagination, service objects (no multi-record operation yet).

## Decisions

- **Model `Book`**, table `books`: `serial_number` string (`null: false`, unique index), `title` and `author` strings (`null: false`), timestamps. The serial number is a string so leading zeros survive; validated with `format: /\A\d{6}\z/` and `uniqueness`. Title and author use `presence`.
  *Alternative:* integer column. Rejected: loses leading zeros (`000123`).
- **UUID primary keys for all tables.** `config.generators` sets `primary_key_type: :uuid`, so every migration and every `references` foreign key is a UUID. Postgres generates them with the built-in `gen_random_uuid()` (PostgreSQL 13+, no extension needed; the compose image will be `postgres:17`). Random UUIDv4 keys are fine at this scale; no need for ordered ids. Because ids are no longer sortable by creation time, any "latest first" ordering must use `created_at` or a business column (lists here use `serial_number`).
  *Alternative:* integer ids. Rejected on the user's request: ids do not leak catalog size or ordering and are safe to generate in any environment.
- **Identifier in URLs is the primary key `id`** (UUID), not the serial number. Serial numbers are data entered by staff, `id` is stable and system-assigned.
- **Malformed ids:** Rails casts a non-UUID string to `nil` for a uuid column, so `find` raises `RecordNotFound` and the existing handler returns 404. No separate validation needed.
- **Client-supplied `id`** is excluded by strong parameters (only `serial_number`, `title`, `author` are permitted).
- **Status is derived, not stored.** `Book#status` returns `"available"` for now; the `borrowing` change replaces its body with a check for an open borrowing. This keeps one source of truth (the borrowing record) and avoids a `status` column that could drift.
- **JSON shape** is produced by `Book#as_json` limited to `id, serial_number, title, author` plus `status`. No serializer gem for four fields.
- **`BooksController`** with `index`, `show`, `create`, `destroy`. Params via `params.expect(book: [:serial_number, :title, :author])`; Rails' JSON parameter wrapping lets clients send a flat body. `create` renders 201, `destroy` renders 204 (`head :no_content`).
- **Errors in `ApplicationController`** via `rescue_from`: `ActiveRecord::RecordNotFound` → 404 `not_found`; `ActiveRecord::RecordInvalid` → 422 `validation_failed` with `details` from `errors`; `ActionController::ParameterMissing` → 400 `bad_request`. (`ActiveRecord::RecordNotUnique` is book-specific and handled in `BooksController`.) A small `render_error(status, code, message, details: nil)` helper builds the body.
- **Errors raised before the controller** (malformed JSON, unknown route) are rendered by the same JSON format through Rails' `exceptions_app` so that no environment shows a debug page or stack trace for them.
- **Race on duplicate serial numbers:** the unique index guarantees integrity; `ActiveRecord::RecordNotUnique` is rescued in `BooksController` and rendered as the same 422 `validation_failed` on `serial_number`.
- **Ordering:** `Book.order(:serial_number)` in `index`.

## Risks / Trade-offs

- [`status` is always `available` until `borrowing` lands] → the method is the single place to change, and the spec only promises the two values.
- [Unbounded `GET /books`] → acceptable for the task's scale; pagination is listed as a possible improvement for the README.
