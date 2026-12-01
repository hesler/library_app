# readers Specification

## Purpose

Staff register the readers of the library and look them up. A reader is identified by a system-assigned UUID and, for library purposes, by a unique six-digit library card number and a unique email address.

## Requirements

### Requirement: List readers
The API SHALL return all readers on `GET /readers`, each with its `id`, `card_number`, `first_name`, `last_name`, `full_name` and `email`, ordered by card number.

#### Scenario: Readers are listed
- **GIVEN** readers with card numbers `100200` and `100100` exist
- **WHEN** staff send `GET /readers`
- **THEN** the response status is 200
- **AND** the body is a JSON array with the reader `100100` first and `100200` second

#### Scenario: No readers exist
- **GIVEN** no readers are registered
- **WHEN** staff send `GET /readers`
- **THEN** the response status is 200 and the body is an empty JSON array

### Requirement: Show a reader
The API SHALL return a single reader on `GET /readers/:id`. An `id` that does not exist or is not a valid UUID SHALL be treated as unknown.

#### Scenario: Reader is found
- **GIVEN** a reader exists
- **WHEN** staff send `GET /readers/:id`
- **THEN** the response status is 200
- **AND** the body contains the reader's `id`, `card_number`, `first_name`, `last_name`, `full_name` and `email`

#### Scenario: Reader is not found
- **WHEN** staff send `GET /readers/:id` for an id that does not exist, or `GET /readers/not-a-uuid`
- **THEN** the response status is 404
- **AND** the error code is `not_found`

### Requirement: Demo data
Running the seed task SHALL create three readers and a few books so that the borrowing scenarios can be tried right after startup. Running it repeatedly MUST NOT create duplicates or fail.

#### Scenario: Seeding an empty database
- **GIVEN** an empty database
- **WHEN** the seed task runs
- **THEN** `GET /readers` returns three readers and `GET /books` returns at least three books, all available

#### Scenario: Seeding twice
- **GIVEN** the seed task has already run
- **WHEN** the seed task runs again
- **THEN** the number of readers and books is unchanged and no error is raised

### Requirement: Card numbers are assigned by the system
The system SHALL assign each reader a six-digit library card number when the reader is registered. Numbers are given out in increasing order starting at `100001`, a number is never given out twice, and a card number cannot be changed later. A card number sent by the client MUST be ignored.

#### Scenario: Card numbers are assigned in order
- **GIVEN** a database that has never had a reader
- **WHEN** staff register three readers one after another
- **THEN** their card numbers are `100001`, `100002` and `100003`

#### Scenario: Concurrent registrations get different card numbers
- **WHEN** several readers are registered at the same moment
- **THEN** every one of them gets a different card number

#### Scenario: Numbers run out
- **GIVEN** every card number up to `999999` has been given out
- **WHEN** staff send `POST /readers` with a first name, a last name and an email
- **THEN** the response status is 503
- **AND** the error code is `numbers_exhausted`
- **AND** no reader is created

#### Scenario: Client-supplied card number is ignored
- **WHEN** staff send `POST /readers` with a card number `123456` in the body
- **THEN** the response status is 201
- **AND** the registered reader has a system-assigned card number different from `123456`

### Requirement: Register a reader by name and email
The API SHALL allow staff to register a reader by providing a first name, a last name and an email address. The first and the last name MUST NOT be blank and SHALL be stored trimmed with inner whitespace collapsed; `full_name` is derived, never accepted. The email MUST be a valid address, unique regardless of letter case, and stored trimmed and lowercased. The `id` SHALL be a UUID assigned by the system; a client-supplied `id` MUST be ignored.

#### Scenario: Reader is registered
- **WHEN** staff send `POST /readers` with first name `Anna`, last name `Nowak` and email `anna@example.com`
- **THEN** the response status is 201
- **AND** the body contains the reader's `id` (a UUID), a six-digit `card_number`, `first_name`, `last_name`, `full_name` equal to `Anna Nowak`, and `email`

#### Scenario: Email is normalized
- **WHEN** staff send `POST /readers` with email `  Anna@Example.COM `
- **THEN** the response status is 201
- **AND** the returned `email` is `anna@example.com`

#### Scenario: Email is already taken
- **GIVEN** a reader with email `anna@example.com` exists
- **WHEN** staff send `POST /readers` with email `ANNA@example.com`
- **THEN** the response status is 422
- **AND** the error code is `validation_failed`
- **AND** `details.email` describes the problem

#### Scenario: Email is not a valid address
- **WHEN** staff send `POST /readers` with email `not-an-email`
- **THEN** the response status is 422
- **AND** the error code is `validation_failed`
- **AND** `details.email` describes the problem

#### Scenario: Full name or email is missing
- **WHEN** staff send `POST /readers` without a first name, with a blank last name or with a blank email
- **THEN** the response status is 422
- **AND** the error code is `validation_failed`
- **AND** `details` names each invalid field

#### Scenario: Request body is missing
- **WHEN** staff send `POST /readers` with an empty body
- **THEN** the response status is 400
- **AND** the error code is `bad_request`

#### Scenario: Client-supplied id is ignored
- **WHEN** staff send `POST /readers` with an `id` in the body
- **THEN** the created reader has a system-generated `id` different from the supplied one

#### Scenario: Names are normalized
- **WHEN** staff send `POST /readers` with first name `  Anna ` and last name ` Nowak   Kowalska `
- **THEN** the response status is 201
- **AND** the returned `first_name` is `Anna`, `last_name` is `Nowak Kowalska` and `full_name` is `Anna Nowak Kowalska`

#### Scenario: A full name alone is not accepted
- **WHEN** staff send `POST /readers` with a `full_name` of `Anna Nowak` and no first name or last name
- **THEN** the response status is 422
- **AND** the error code is `validation_failed`
- **AND** `details` names `first_name` and `last_name`
