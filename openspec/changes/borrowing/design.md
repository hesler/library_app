# Design

## Context

Books (UUID keys, derived `Book#status` that always returns `available`) and readers exist. Errors are rendered by `ApplicationController#render_error`; controllers handle their own unique-index races. `docs/architecture.md` already sketches `Borrowing`, `Books::Borrow` and `Books::Return`. See `proposal.md` for scope.

## Goals / Non-Goals

**Goals:**
- One source of truth for availability: the borrowing records.
- Correct under concurrent requests (two borrows of one book, borrow vs delete).
- List endpoint without N+1 queries.

**Non-Goals:**
- Reminder columns and jobs (the `due-reminders` change adds what it needs to `borrowings`).
- A serializer gem or presenter layer.

## Decisions

- **Table `borrowings`:** UUID key; `book_id` and `reader_id` (UUID foreign keys, NOT NULL, indexed); `borrowed_at` (datetime, NOT NULL); `due_on` (date, NOT NULL); `returned_at` (datetime, null while borrowed). The foreign key to books is `on_delete: :cascade` (deleting a returned book removes its history in the database); the key to readers is restrictive (readers cannot be deleted anyway).
- **One open borrowing per book is a database rule:** partial unique index on `borrowings (book_id) WHERE returned_at IS NULL`. The model and service rely on it as the final guard against races.
- **Model `Borrowing`:** `belongs_to :book`, `belongs_to :reader`; `LOAN_PERIOD = 30.days`; `due_on` is set from `borrowed_at` on create (`(borrowed_at + LOAN_PERIOD).to_date`, UTC); scope `open` (`returned_at IS NULL`).
- **`Book`:** `has_many :borrowings` (history, ordered by `borrowed_at` descending when shown), `has_one :current_borrowing, -> { open }, class_name: "Borrowing"`. `status` becomes `current_borrowing ? "borrowed" : "available"`: derived, not stored, so it cannot drift. `GET /books` uses `includes(current_borrowing: :reader)` and `GET /books/:id` preloads the history with readers, so queries per request stay constant.
- **JSON:** `Book#as_json` adds `current_borrowing` (`borrowed_at`, `due_on` and a nested `reader` with `id`, `card_number`, `full_name`; null when available) and, for the details view only, `borrowings` (history with the reader's `email` too). `Borrowing#as_json` returns `id`, `borrowed_at`, `due_on`, `returned_at`, `reader`. Plain `as_json` options, no new layer.
- **Service objects** (justified: each changes two or more records or has business rules, as `docs/architecture.md` says):
  - `Books::Borrow.call(book:, card_number:)`: find the reader by card number, then inside `book.with_lock` check there is no open borrowing and create one. A `RecordNotUnique` from the partial index is turned into the same "already borrowed" error (belt and braces if the lock is bypassed).
  - `Books::Return.call(book:)`: inside `book.with_lock`, find the open borrowing or fail, set `returned_at`.
  - Domain errors live in the `Books` module: `AlreadyBorrowed`, `NotBorrowed`, `ReaderNotFound`, `Borrowed` (delete refused).
- **Delete guard:** `BooksController#destroy` takes the same `with_lock` and raises `Books::Borrowed` when there is an open borrowing, so delete cannot interleave with a borrow.
- **Endpoints:** `post :borrow` and `post :return` as member routes of `books`, handled by `BooksController#borrow` and `#return_book` (the action cannot be named `return`). Borrow responds 201 with the borrowing, return responds 200 with the finished borrowing. Params: `params.expect(:card_number)`-style, missing card number is the existing 400.
- **Error mapping** in `BooksController` via `rescue_from`: `AlreadyBorrowed` → 409 `book_already_borrowed`; `NotBorrowed` → 409 `book_not_borrowed`; `Borrowed` → 409 `book_borrowed`; `ReaderNotFound` → 404 `reader_not_found`. An unknown or malformed book id stays 404 `not_found`.
- **Time:** `Time.current` (UTC) everywhere; specs use `travel_to`.
- **Docs:** update `docs/architecture.md` (error codes, `current_borrowing`) in this change.

## Risks / Trade-offs

- [Row lock on the book serializes borrow/return/delete of one book] → acceptable; operations are short and per book.
- [`due_on` is a date computed in UTC] → staff in another time zone may see a day of difference near midnight; documented as a known limitation for the README.
- [History is unbounded in `GET /books/:id`] → fine for a single book; pagination stays out of scope.
- [Cascade delete removes history permanently] → deliberate, per the agreed rule (returned books may be deleted with their history).
