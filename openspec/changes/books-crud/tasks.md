# Tasks

## 1. Project conventions

- [x] 1.1 Configure UUID as the default primary key type for generators (`config.generators`) and document the convention in `docs/architecture.md`. Verify: a generated migration contains `id: :uuid`, and `bin/ci` stays green.

## 2. Book model

- [x] 2.1 Generate the `books` migration and `Book` model (`serial_number`, `title`, `author`, NOT NULL, unique index on `serial_number`). Verify: `bin/rails db:migrate` runs and `db/schema.rb` shows the table with a uuid primary key and the index.
- [x] 2.2 Model specs and validations for serial number (six digits, unique), title and author presence, and `Book#status` returning `available`. Verify: `bin/rspec spec/models/book_spec.rb` is green (written first, red before the code).
- [x] 2.3 Add a `Book` factory with unique serial numbers. Verify: `build(:book)` is valid in the model spec.

## 3. Error handling

- [x] 3.1 Add JSON error rendering to `ApplicationController` (`not_found`, `validation_failed` with `details`, `bad_request`). Verify: request specs for the error scenarios in `spec/requests/books_spec.rb` pass.

- [x] 3.2 Render the standard JSON error for malformed JSON bodies (400 `bad_request`) and unknown routes (404 `not_found`) in every environment, without stack traces, including development (e.g. an `exceptions_app` or equivalent). Verify: request specs for both scenarios pass, and `curl` against the development server returns the standard body.

## 4. Endpoints

- [x] 4.1 `POST /books` with 201 (id is a generated UUID, a supplied id is ignored), 422 (format, duplicate, blank fields, including the unique-index race) and 400 (empty body). Verify: matching request-spec scenarios pass.
- [x] 4.2 `GET /books` ordered by serial number, including the empty case. Verify: matching request-spec scenarios pass.
- [x] 4.3 `GET /books/:id` with 200, 404 and malformed id (404). Verify: matching request-spec scenarios pass.
- [x] 4.4 `DELETE /books/:id` with 204 and 404. Verify: matching request-spec scenarios pass.

## 5. Wrap-up

- [x] 5.1 Run the full suite and linters. Verify: `bin/ci` passes.
