# borrowing Specification

## Purpose

Staff lend a book to a reader identified by a library card number and take it back. Each loan lasts 30 days and is kept as history. A book has at most one borrower at a time.

## Requirements

### Requirement: Borrow a book
The API SHALL allow staff to lend an available book to a reader by `POST /books/:id/borrow` with the reader's library card number. The system MUST record the borrow date and set the due date to 30 days after it. A book that is already borrowed MUST NOT be lent again.

#### Scenario: Available book is borrowed
- **GIVEN** an available book and a reader with card number `100001`
- **WHEN** staff send `POST /books/:id/borrow` with card number `100001`
- **THEN** the response status is 201
- **AND** the body contains the borrowing's `id`, `borrowed_at`, `due_on` (30 days after the borrow date), `returned_at` equal to null, and the reader's data
- **AND** `GET /books/:id` reports the book as `borrowed`

#### Scenario: Book is already borrowed
- **GIVEN** a book that is currently borrowed
- **WHEN** staff send `POST /books/:id/borrow` with any valid card number
- **THEN** the response status is 409
- **AND** the error code is `book_already_borrowed`
- **AND** the existing borrowing is unchanged

#### Scenario: Two staff members borrow the same book at once
- **GIVEN** an available book
- **WHEN** two borrow requests for it are processed at the same time
- **THEN** exactly one of them succeeds with 201 and the other gets 409 `book_already_borrowed`

#### Scenario: Reader is unknown
- **WHEN** staff send `POST /books/:id/borrow` with a card number that belongs to no reader
- **THEN** the response status is 404
- **AND** the error code is `reader_not_found`
- **AND** the book stays available

#### Scenario: Book is unknown
- **WHEN** staff send `POST /books/:id/borrow` for a book id that does not exist or is not a valid UUID
- **THEN** the response status is 404
- **AND** the error code is `not_found`

#### Scenario: Card number is missing
- **WHEN** staff send `POST /books/:id/borrow` without a card number
- **THEN** the response status is 400
- **AND** the error code is `bad_request`

#### Scenario: Book is borrowed again after being returned
- **GIVEN** a book that was borrowed and returned
- **WHEN** staff borrow it again, for the same or another reader
- **THEN** the response status is 201 and the book's history contains both borrowings

### Requirement: Return a book
The API SHALL allow staff to take back a borrowed book by `POST /books/:id/return`. The system MUST record the return date and the book MUST become available again.

#### Scenario: Borrowed book is returned
- **GIVEN** a borrowed book
- **WHEN** staff send `POST /books/:id/return`
- **THEN** the response status is 200
- **AND** the body is the finished borrowing with `returned_at` set
- **AND** `GET /books/:id` reports the book as `available`

#### Scenario: Book is not borrowed
- **GIVEN** an available book
- **WHEN** staff send `POST /books/:id/return`
- **THEN** the response status is 409
- **AND** the error code is `book_not_borrowed`

#### Scenario: Returning a book twice
- **GIVEN** a book that was just returned
- **WHEN** staff send `POST /books/:id/return` again
- **THEN** the response status is 409
- **AND** the error code is `book_not_borrowed`

#### Scenario: Book is unknown
- **WHEN** staff send `POST /books/:id/return` for a book id that does not exist or is not a valid UUID
- **THEN** the response status is 404
- **AND** the error code is `not_found`

### Requirement: Borrowing history
The system SHALL keep every borrowing of a book, borrowed or returned, as history. Each entry MUST show the borrow date, due date, return date (null while borrowed) and the reader's data (`id`, `card_number`, `first_name`, `last_name`, `full_name`, `email`). History is shown newest first.

#### Scenario: History of a book
- **GIVEN** a book borrowed by reader A and returned, then borrowed by reader B and still borrowed
- **WHEN** staff send `GET /books/:id`
- **THEN** `borrowings` lists the borrowing by B first (`returned_at` null) and the one by A second (`returned_at` set)
- **AND** each entry contains the reader's `id`, `card_number`, `first_name`, `last_name`, `full_name` and `email`

#### Scenario: Book that was never borrowed
- **GIVEN** a book that was never borrowed
- **WHEN** staff send `GET /books/:id`
- **THEN** `borrowings` is an empty array
