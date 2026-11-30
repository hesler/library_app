# Architecture

Small Rails API. The goal is clarity for a reviewer, not a framework.

## Domain

- `Book`: `serial_number` (unique, 6 digits), `title`, `author`. Has many `Borrowing`s.
- `Reader`: `card_number` (unique, 6 digits), `full_name`, `email` (unique). Has many `Borrowing`s.
- `Borrowing`: `book`, `reader`, `borrowed_at`, `due_on` (borrowed_at + 30 days), `returned_at` (nil while borrowed), reminder timestamps. A book is borrowed iff it has a borrowing with `returned_at IS NULL`. The database enforces at most one open borrowing per book (partial unique index).

## Layout

- `app/models`: validations, associations, scopes (`Book.borrowed`, `Borrowing.open`).
- `app/services`: `Books::Borrow`, `Books::Return` (one public `call`, raise domain errors).
- `app/jobs/due_reminders_job.rb`: runs daily (`config/recurring.yml`), sends reminders for borrowings due in 3 days and due today, skips returned ones, records what was sent so a re-run does not duplicate mails.
- `app/mailers/reminder_mailer.rb`: payload is logged (delivery method `:logger` in production) and visible in the mailer preview.
- `app/controllers`: thin, JSON only.

## Error format

```json
{ "error": { "code": "book_already_borrowed", "message": "Book is already borrowed" } }
```

Validation errors use status 422 with `details` per field; conflicts use 409; missing records 404.
