# Tasks

## 1. Borrowing model

- [ ] 1.1 Generate the `borrowings` migration and `Borrowing` model (UUID key; `book_id`, `reader_id`, `borrowed_at`, `due_on` NOT NULL, `returned_at` nullable; foreign keys with `on_delete: :cascade` for books and restrictive for readers; indexes; partial unique index on `book_id` where `returned_at IS NULL`). Verify: `bin/rails db:migrate` runs and `db/schema.rb` shows the table, keys and partial index.
- [ ] 1.2 Model specs: associations, `due_on` is 30 days after `borrowed_at`, `open` scope, the database rejects a second open borrowing for one book (insert bypassing validations) but accepts a new one after the first is returned, cascade removal when the book is deleted, `as_json` shape with reader data. Verify: `bin/rspec spec/models/borrowing_spec.rb` is green (written first, red before the code).
- [ ] 1.3 Add a `Borrowing` factory (and a `:returned` trait). Verify: `build(:borrowing)` is valid in the model spec.

## 2. Book status and JSON

- [ ] 2.1 `Book` associations (`borrowings`, `current_borrowing`), real `status`, `current_borrowing` in `as_json`, `borrowings` history (newest first) in the details view. Verify: updated `spec/models/book_spec.rb` is green (status borrowed/available, JSON shape with and without a borrowing).

## 3. Services

- [ ] 3.1 `Books::Borrow` with domain errors (`AlreadyBorrowed`, `ReaderNotFound`) and `Books::Return` with `NotBorrowed`. Verify: `spec/services/books/borrow_spec.rb` and `return_spec.rb` cover success, due date, already borrowed, unknown reader, not borrowed, returning twice, borrowing again after return, and a simulated lost race (stale pre-check, the partial index raises `RecordNotUnique`, result is `AlreadyBorrowed`).

## 4. Endpoints

- [ ] 4.1 `POST /books/:id/borrow` (201, 409, 404 `reader_not_found`, 404 `not_found`, 400 missing card number) and `POST /books/:id/return` (200, 409 twice and not borrowed, 404). Verify: matching request specs in `spec/requests/borrowings_spec.rb` pass.
- [ ] 4.2 `GET /books` and `GET /books/:id` with real status, `current_borrowing` and history; no N+1 (a request spec compares query counts for 1 and several borrowed books). Verify: updated scenarios in `spec/requests/books_spec.rb` pass, including the borrowed-in-list and history scenarios.
- [ ] 4.3 `DELETE /books/:id` returns 409 `book_borrowed` for a borrowed book and deletes a returned book together with its history. Verify: matching request specs pass.

## 5. Docs and wrap-up

- [ ] 5.1 Update `docs/architecture.md` (new error codes, `current_borrowing`, services and the delete guard). Verify: the document matches the implementation.
- [ ] 5.2 Run the full suite and linters. Verify: `bin/ci` passes.
