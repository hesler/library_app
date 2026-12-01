# books Specification

## Purpose

Staff maintain the catalog of books owned by the library and can see, for every book, whether it is currently available or borrowed.

## Requirements

### Requirement: Book identifiers are UUIDs
Every book SHALL be identified by a UUID in the `id` field, assigned by the system. Staff MUST NOT be able to choose it. An `id` that is not a valid UUID SHALL be treated like an unknown book.

#### Scenario: Id is a UUID
- **WHEN** a book is created
- **THEN** its `id` matches the UUID format (`xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx`)

#### Scenario: Client-supplied id is ignored
- **WHEN** staff send `POST /books` with an `id` in the body
- **THEN** the created book has a system-generated `id` different from the supplied one

#### Scenario: Malformed id
- **WHEN** staff send `GET /books/not-a-uuid`
- **THEN** the response status is 404
- **AND** the error code is `not_found`

### Requirement: Delete a book
The API SHALL allow staff to delete a book by its `id` (a UUID) unless it is currently borrowed. Deleting a book MUST also delete its borrowing history. After deletion the book MUST no longer appear in any response.

#### Scenario: Book is deleted
- **GIVEN** a book exists that is not borrowed
- **WHEN** staff send `DELETE /books/:id`
- **THEN** the response status is 204 with an empty body
- **AND** `GET /books/:id` for the same id returns 404

#### Scenario: Returned book is deleted with its history
- **GIVEN** a book that was borrowed and returned
- **WHEN** staff send `DELETE /books/:id`
- **THEN** the response status is 204
- **AND** the book's borrowings no longer exist

#### Scenario: Borrowed book cannot be deleted
- **GIVEN** a book that is currently borrowed
- **WHEN** staff send `DELETE /books/:id`
- **THEN** the response status is 409
- **AND** the error code is `book_borrowed`
- **AND** the book and its borrowing still exist

#### Scenario: Deleting an unknown book
- **WHEN** staff send `DELETE /books/:id` for an id that does not exist
- **THEN** the response status is 404
- **AND** the error code is `not_found`

### Requirement: List books with availability
The API SHALL return all books on `GET /books`, each with its `id`, `serial_number`, `title`, `author`, `status` (`available` or `borrowed`) and `current_borrowing`. For a borrowed book `current_borrowing` contains `borrowed_at`, `due_on` and a nested `reader` object with the reader's `id`, `card_number`, `first_name`, `last_name` and `full_name`; for an available book it is null. Books MUST be ordered by serial number.

#### Scenario: Books are listed
- **GIVEN** books with serial numbers `000200` and `000100` exist
- **WHEN** staff send `GET /books`
- **THEN** the response status is 200
- **AND** the body is a JSON array with the book `000100` first and `000200` second
- **AND** each element has `status` equal to `available` and `current_borrowing` equal to null

#### Scenario: Borrowed book in the list
- **GIVEN** the book `000100` is borrowed by a reader and the book `000200` is available
- **WHEN** staff send `GET /books`
- **THEN** `000100` has `status` `borrowed` and `current_borrowing` with the borrow date, due date and the reader's data
- **AND** `000200` has `status` `available` and `current_borrowing` equal to null

#### Scenario: No books exist
- **GIVEN** the catalog is empty
- **WHEN** staff send `GET /books`
- **THEN** the response status is 200 and the body is an empty JSON array

### Requirement: Show a book
The API SHALL return a single book on `GET /books/:id` with its `id`, `serial_number`, `title`, `author`, `status`, `current_borrowing` (as in the list) and `borrowings`, the full borrowing history.

#### Scenario: Book is found
- **GIVEN** a book exists
- **WHEN** staff send `GET /books/:id`
- **THEN** the response status is 200
- **AND** the body contains the book's `id`, `serial_number`, `title`, `author`, `status`, `current_borrowing` and `borrowings`

#### Scenario: Book is not found
- **WHEN** staff send `GET /books/:id` for an id that does not exist
- **THEN** the response status is 404
- **AND** the error code is `not_found`

### Requirement: Consistent error format
Every error response from the API SHALL be JSON of the form `{ "error": { "code", "message" } }`; validation errors (422) SHALL additionally contain `details`, an object mapping each invalid field to a list of messages. Error responses MUST NOT expose stack traces or SQL.

#### Scenario: Validation error shape
- **WHEN** a request fails validation
- **THEN** the body is `{ "error": { "code": "validation_failed", "message": "...", "details": { "<field>": ["..."] } } }`

#### Scenario: Malformed JSON body
- **WHEN** a request is sent with a body that is not valid JSON
- **THEN** the response status is 400
- **AND** the error code is `bad_request`
- **AND** the body contains no stack trace

#### Scenario: Unknown route
- **WHEN** a request is sent to a path that no endpoint serves
- **THEN** the response status is 404
- **AND** the error code is `not_found`
- **AND** the body contains no stack trace

### Requirement: Add a book with a system-assigned serial number
The API SHALL allow staff to add a book by providing a title and an author. The system SHALL assign the book's six-digit serial number when it is created: numbers are given out in increasing order starting at `200001`, a number is never given out twice (not even after the book is deleted) and a serial number cannot be changed later. A serial number sent by the client MUST be ignored. Title and author MUST NOT be blank. A created book MUST be reported as available.

#### Scenario: Book is created
- **WHEN** staff send `POST /books` with title `Dune` and author `Frank Herbert`
- **THEN** the response status is 201
- **AND** the body contains the book's `id`, a six-digit `serial_number`, `title`, `author` and `status` equal to `available`

#### Scenario: Serial numbers are assigned in order
- **GIVEN** a catalog that has never had a book
- **WHEN** staff add three books one after another
- **THEN** their serial numbers are `200001`, `200002` and `200003`

#### Scenario: Serial number of a deleted book is not reused
- **GIVEN** the book with serial number `200003` was the last one added and has been deleted
- **WHEN** staff add another book
- **THEN** its serial number is `200004`

#### Scenario: Concurrent additions get different numbers
- **WHEN** several books are added at the same moment
- **THEN** every one of them gets a different serial number

#### Scenario: Numbers run out
- **GIVEN** every serial number up to `999999` has been given out
- **WHEN** staff send `POST /books` with a title and an author
- **THEN** the response status is 503
- **AND** the error code is `numbers_exhausted`
- **AND** no book is created

#### Scenario: Client-supplied serial number is ignored
- **WHEN** staff send `POST /books` with a serial number `123456` in the body
- **THEN** the response status is 201
- **AND** the created book has a system-assigned serial number different from `123456`

#### Scenario: Title or author is missing
- **WHEN** staff send `POST /books` without a title or with a blank author
- **THEN** the response status is 422
- **AND** the error code is `validation_failed`
- **AND** `details` names each invalid field

#### Scenario: Request body is missing
- **WHEN** staff send `POST /books` with an empty body
- **THEN** the response status is 400
- **AND** the error code is `bad_request`
