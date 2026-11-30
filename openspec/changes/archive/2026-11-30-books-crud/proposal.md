# Proposal

## Why

Library staff need to keep a catalog of the books the library owns before anything can be borrowed. This is the first slice of the Library App API: it creates the `Book` record and the staff-facing endpoints around it, and every later change (readers, borrowing, reminders) builds on it.

## What Changes

- Add the `Book` entity: UUID `id`, unique six-digit serial number, title, author.
- Establish UUID primary keys as the convention for every table in the app.
- `POST /books` adds a book.
- `DELETE /books/:id` removes a book.
- `GET /books` lists all books, each with an availability status.
- `GET /books/:id` returns one book with its availability status.
- Introduce the JSON error format described in `docs/architecture.md` (404, 422, 400).

## Capabilities

### New Capabilities
- `books`: Staff manage the catalog of books (add, delete, list, show) and see whether each book is available or borrowed.

### Modified Capabilities
<!-- none -->

## Impact

- Touches only the `books` capability.
- New table `books` (UUID primary key), UUID as the default primary key type for generators, new `BooksController`, shared JSON error handling in `ApplicationController`.
- No new gems.
- Every book is reported as `available` here, because borrowing does not exist yet. The `borrowing` change makes the status real and adds the borrowing history to `GET /books/:id`.

## Out of Scope

- Readers, borrowing, borrowing history, the 409 rule when deleting a borrowed book, due-date reminders (separate changes).
- Updating a book's title or author (not required by the task).
- Pagination, search and filtering.
- Docker packaging and README (the `docker-delivery` change).
- Authentication and authorization.
