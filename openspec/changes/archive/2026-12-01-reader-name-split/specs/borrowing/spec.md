# Spec Delta

## MODIFIED Requirements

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
