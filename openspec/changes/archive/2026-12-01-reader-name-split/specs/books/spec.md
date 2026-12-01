# Spec Delta

## MODIFIED Requirements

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
