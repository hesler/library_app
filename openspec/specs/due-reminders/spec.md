# due-reminders Specification

## Purpose

Readers receive email reminders to return a borrowed book: one three days before the due date and one on the due date. The library does not deliver real email; the reminder payload is logged so that it can be inspected.

## Requirements

### Requirement: Reminder three days before the due date
The system SHALL send the reader an email reminder when a borrowed book is due in at most three days and the due date has not yet arrived, once per borrowing. The email MUST be addressed to the reader's email address and state the book's title and the due date.

#### Scenario: Book is due in three days
- **GIVEN** a book borrowed by a reader 27 days ago, not yet returned
- **WHEN** the daily reminder job runs
- **THEN** one email is sent to the reader's address
- **AND** it names the book's title and the due date

#### Scenario: Book is due in more than three days
- **GIVEN** a borrowed book that is due in four days
- **WHEN** the daily reminder job runs
- **THEN** no email is sent for it

#### Scenario: Job runs twice on the same day
- **GIVEN** the reminder for a borrowing was already sent
- **WHEN** the daily reminder job runs again
- **THEN** no second email is sent for that reminder

### Requirement: Reminder on the due date
The system SHALL send the reader an email reminder on the due date of a borrowed book that has not been returned, once per borrowing. The email MUST state the book's title and the due date.

#### Scenario: Book is due today
- **GIVEN** a borrowed book whose due date is today
- **WHEN** the daily reminder job runs
- **THEN** one email is sent to the reader's address naming the book's title and stating that it is due today

#### Scenario: Both reminders over the life of a borrowing
- **GIVEN** a book borrowed 27 days ago
- **WHEN** the job runs on day 27, again on day 28, and on day 30 after the borrow date
- **THEN** exactly two emails are sent in total: one on day 27 and one on day 30

### Requirement: No reminders for returned books
The system MUST NOT send a reminder for a borrowing that has been returned.

#### Scenario: Book is returned before the reminder
- **GIVEN** a book that was due in three days and has since been returned
- **WHEN** the daily reminder job runs
- **THEN** no email is sent for it

#### Scenario: Book is returned after the first reminder
- **GIVEN** the reminder three days before the due date was sent and the book was then returned
- **WHEN** the job runs on the due date
- **THEN** no email is sent for it

### Requirement: Catch-up after a missed run
When the reminder job did not run on some day, the system SHALL send the missed reminders on its next run, still at most once per reminder. A reminder for the time before the due date MUST NOT be sent once the due date has arrived.

#### Scenario: Job did not run for two days
- **GIVEN** a borrowing that is due in one day and has not received any reminder
- **WHEN** the daily reminder job runs
- **THEN** one email is sent: the reminder for the time before the due date

#### Scenario: Due date was missed entirely
- **GIVEN** a borrowing whose due date was yesterday and that has not received the due date reminder
- **WHEN** the daily reminder job runs
- **THEN** one email is sent that states the book was due on yesterday's date
- **AND** it is not sent again on later runs

#### Scenario: Reminder for the time before the due date is not sent late
- **GIVEN** a borrowing whose due date is today that has not received any reminder
- **WHEN** the daily reminder job runs
- **THEN** only the due date reminder is sent

### Requirement: Failures do not block other reminders
A failure to send one reminder MUST NOT prevent the other reminders from being sent in the same run, and the failed reminder MUST be tried again on the next run.

#### Scenario: One delivery fails
- **GIVEN** two borrowings need a reminder and delivery fails for the first one
- **WHEN** the daily reminder job runs
- **THEN** the second reader still receives the email
- **AND** the first reminder is attempted again on the next run

### Requirement: Reminders are visible without real email
The system SHALL NOT deliver reminders to any external mail server. Every reminder MUST be written to the application log with its sender, recipient, subject and body, and in development the reminder emails MUST be viewable as mailer previews.

#### Scenario: Reminder payload is logged
- **WHEN** a reminder is sent
- **THEN** the application log contains the sender, the recipient address, the subject and the body of the email

#### Scenario: Preview in development
- **GIVEN** the application runs in development
- **WHEN** a developer opens the mailer preview page
- **THEN** both reminder emails (three days before, on the due date) can be viewed

### Requirement: Daily schedule
The reminder job SHALL run automatically once a day at 08:00 UTC when the application's job scheduler is running.

#### Scenario: Scheduled run
- **GIVEN** the application runs with its job scheduler
- **WHEN** 08:00 UTC is reached
- **THEN** the reminder job runs once

### Requirement: Reminder sender
Every reminder email SHALL be sent from the library's address, `Library <library@example.com>`, so that a reader can recognise who it comes from.

#### Scenario: Sender of a reminder
- **WHEN** a reminder is sent for a borrowed book
- **THEN** the email's sender is `Library <library@example.com>`
