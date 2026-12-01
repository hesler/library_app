# Spec Delta

## REMOVED Requirements

### Requirement: Add a book
**Reason**: The serial number is no longer chosen by staff. The system assigns it, so the scenarios about a taken or malformed client-supplied serial number no longer exist.
**Migration**: Use "Add a book with a system-assigned serial number": send only the title and the author and read the serial number from the response.

## ADDED Requirements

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
