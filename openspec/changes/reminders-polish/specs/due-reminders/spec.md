# Spec Delta

## ADDED Requirements

### Requirement: Reminder sender
Every reminder email SHALL be sent from the library's address, `Library <library@example.com>`, so that a reader can recognise who it comes from.

#### Scenario: Sender of a reminder
- **WHEN** a reminder is sent for a borrowed book
- **THEN** the email's sender is `Library <library@example.com>`

## MODIFIED Requirements

### Requirement: Reminders are visible without real email
The system SHALL NOT deliver reminders to any external mail server. Every reminder MUST be written to the application log with its sender, recipient, subject and body, and in development the reminder emails MUST be viewable as mailer previews.

#### Scenario: Reminder payload is logged
- **WHEN** a reminder is sent
- **THEN** the application log contains the sender, the recipient address, the subject and the body of the email

#### Scenario: Preview in development
- **GIVEN** the application runs in development
- **WHEN** a developer opens the mailer preview page
- **THEN** both reminder emails (three days before, on the due date) can be viewed
