# Tasks

## 1. Reader serializers

- [x] 1.1 Add `spec/serializers/reader_serializer_spec.rb` and `reader_summary_serializer_spec.rb` (exact key order: with email, without email), then `app/serializers/reader_serializer.rb` and `reader_summary_serializer.rb`. Verify: the specs pass.

## 2. Borrowing and book serializers

- [x] 2.1 Add `spec/serializers/borrowing_serializer_spec.rb` (moved from `Borrowing#as_json` spec; exact keys, full reader) and `app/serializers/borrowing_serializer.rb`. Verify: the spec passes.
- [x] 2.2 Add `spec/serializers/book_serializer_spec.rb` (moved from `Book#as_json` specs: available book with `current_borrowing: null` and no history, current borrowing with summary reader without email, history newest first with full reader, empty history) and `app/serializers/book_serializer.rb`. Verify: the spec passes.

## 3. Switch controllers, remove overrides

- [x] 3.1 Render serializers in `BooksController` (index, show with `history: true`, create, borrow, return_book) and `ReadersController` (index, show, create). Verify: request specs pass UNCHANGED (`git diff` shows no edits under `spec/requests`).
- [x] 3.2 Delete the `as_json` overrides, `current_borrowing_json` and `borrowings_history` from `Book`, `Borrowing`, `Reader`, and the matching `#as_json` examples from the model specs. Verify: `bin/rspec` passes, no `as_json` left in `app/models`.

## 4. Docs and equivalence

- [x] 4.1 Describe `app/serializers` and the three reader shapes in `docs/architecture.md`. Verify: the text matches the code.
- [ ] 4.2 Run the real-stack comparison against `origin/main` (worktree, separate databases, identical seed) for every endpoint (books index/show/create/borrow/return/delete, readers index/show/create, validation errors) and diff the response bodies; check the log for no new queries on `GET /books`. Verify: bodies are identical.
- [ ] 4.3 Run `bin/ci` from a fresh test database (`RAILS_ENV=test bin/rails db:drop db:create db:schema:load`). Verify: green.
