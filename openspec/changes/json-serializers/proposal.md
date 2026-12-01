# Proposal

## Why

The JSON shape of the API is defined by overriding `as_json` in three models. `Book#as_json` takes a custom `history:` option, builds the `current_borrowing` hash by hand and hides the reader's email, while `Borrowing#as_json` and `Reader#as_json` do the same job with `only:`, `include:` and `methods:` options. Presentation is mixed into the data models, the three variants of a reader (full, summary without email, nested in a borrowing) are spread across two files, and `render json: record` hides which shape an endpoint returns. Plain serializer classes make each response shape explicit and testable on its own.

## What Changes

- Add plain Ruby serializer classes in `app/serializers` (no gem): `ReaderSerializer` (full: id, card_number, first_name, last_name, full_name, email), `ReaderSummarySerializer` (same without email), `BorrowingSerializer` (id, borrowed_at, due_on, returned_at, full reader) and `BookSerializer` (id, serial_number, title, author, status, current_borrowing with summary reader, optional `history`).
- Remove the three `as_json` overrides from `Book`, `Borrowing` and `Reader`, together with `Book#current_borrowing_json` and `Book#borrowings_history` (history ordering moves to the serializer). `Book#status` stays in the model.
- Controllers render serializers explicitly instead of `render json: record`.
- Move the model `#as_json` specs into serializer specs (`spec/serializers`).
- Document the serializers in `docs/architecture.md`.
- Behavior is preserved: same fields, same field order, same status codes. Request specs pass unchanged, and responses are compared byte for byte against `origin/main` on the running stack.

## Capabilities

### New Capabilities
<!-- none -->

### Modified Capabilities
<!-- none: behavior-preserving refactor, no externally observable change (the change declares skip_specs) -->

## Impact

- `app/serializers/*` (new), `app/models/{book,borrowing,reader}.rb`, `app/controllers/{books,readers}_controller.rb`, `spec/serializers/*` (new), `spec/models/{book,borrowing,reader}_spec.rb`, `docs/architecture.md`.
- No schema, API contract or gem change.

## Out of Scope

- Any change to the JSON shape, field names or status codes.
- A serializer gem, a base class or a DSL; error responses (`render_error`) are untouched.
- Pagination, versioning or sparse fieldsets.
