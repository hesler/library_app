# Proposal

## Why

The library needs to know which books are out, who has them and since when. Staff must be able to lend a book to a reader, take it back, and see the full borrowing history of a book. This change connects the two existing capabilities, books and readers, and makes the book `status` real.

## What Changes

- Add the `Borrowing` entity: a book lent to a reader, with the borrow date, a due date 30 days later and a return date.
- `POST /books/:id/borrow` lends a book to the reader identified by a library card number.
- `POST /books/:id/return` takes a borrowed book back.
- A book is `borrowed` while it has a borrowing without a return date, otherwise `available`. At most one open borrowing per book.
- `GET /books` and `GET /books/:id` report the real status and, for a borrowed book, the current borrowing (since when, due date, who).
- `GET /books/:id` also returns the full borrowing history (borrow date, due date, return date, reader's data).
- `DELETE /books/:id` is refused with 409 while the book is borrowed; a returned book is deleted together with its history.

## Capabilities

### New Capabilities
- `borrowing`: Staff lend books to readers and take them back; the system keeps the history and enforces one borrower at a time.

### Modified Capabilities
- `books`: status becomes real; list and details show the current borrowing; details include the borrowing history; deletion is refused for a borrowed book.

## Impact

- New table `borrowings` (UUID primary key, foreign keys to books and readers, partial unique index for one open borrowing per book).
- New service objects `Books::Borrow` and `Books::Return`, new `BooksController` actions (`borrow`, `return_book`), changes to `Book`, `BooksController` and the book JSON.
- New error codes: `book_already_borrowed`, `book_not_borrowed`, `book_borrowed` (409), `reader_not_found` (404).
- No new gems.

## Out of Scope

- Due-date reminders and the columns that track them (the `due-reminders` change).
- Renewals, reservations, overdue fines, limits on loans per reader.
- Editing or deleting borrowings, reader history endpoint.
- Pagination of the history.
- Authentication and authorization.
