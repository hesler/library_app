# Spec Delta

## MODIFIED Requirements

### Requirement: List books with availability
The API SHALL return all books on `GET /books`, each with its `id`, `serial_number`, `title`, `author`, `status` (`available` or `borrowed`) and `current_borrowing`. For a borrowed book `current_borrowing` contains `borrowed_at`, `due_on` and a nested `reader` object with the reader's `id`, `card_number` and `full_name`; for an available book it is null. Books MUST be ordered by serial number.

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
