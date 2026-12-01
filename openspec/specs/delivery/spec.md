# delivery Specification

## Purpose

A reviewer can start the whole application from a clean checkout with a single command and try it immediately. The setup is documented in a short README.

## Requirements

### Requirement: One-command start
Running `docker compose up` from a clean checkout, with no extra files or environment variables, SHALL build and start the application and its PostgreSQL database. The API MUST then answer over plain HTTP on `http://localhost:3000`, and `GET /up` MUST return 200 once the application is ready.

#### Scenario: Clean start
- **GIVEN** a machine with Docker and a clean checkout of the repository
- **WHEN** the reviewer runs `docker compose up`
- **THEN** the database and the application containers start
- **AND** `GET http://localhost:3000/up` returns 200
- **AND** `GET http://localhost:3000/books` returns 200 with a JSON array

#### Scenario: Plain HTTP is not redirected
- **WHEN** a client sends `GET http://localhost:3000/books` over plain HTTP
- **THEN** the response is the JSON list itself, not a redirect to HTTPS

#### Scenario: Database is not ready yet
- **WHEN** the stack starts and PostgreSQL takes a few seconds to accept connections
- **THEN** the application container waits for the database and starts once it is ready, without manual intervention

### Requirement: Database is prepared automatically
On start the application SHALL create and migrate its databases when they do not exist, and a fresh database MUST contain the demo data (three readers and five books) so that the API can be tried at once.

#### Scenario: Fresh database
- **GIVEN** no database volume exists
- **WHEN** the stack starts
- **THEN** `GET /readers` returns three readers and `GET /books` returns five available books

#### Scenario: Restart keeps data
- **GIVEN** the stack has been running and a book was borrowed
- **WHEN** the containers are stopped and started again without removing the volume
- **THEN** the borrowing is still there and the demo data is not duplicated

#### Scenario: Reset
- **WHEN** the reviewer removes the stack together with its volume (`docker compose down -v`) and starts it again
- **THEN** the application starts from a fresh database with the demo data

### Requirement: Reminders run in the compose setup
The reminder job SHALL be scheduled and executed by the application under `docker compose up`, without a separate command. The reminder emails MUST be visible in the application's container logs.

#### Scenario: Job is registered
- **WHEN** the stack is running
- **THEN** the daily reminder job is registered with the scheduler

#### Scenario: Reminder is visible in the logs
- **GIVEN** a borrowing that is due in three days
- **WHEN** the reviewer runs the reminder job inside the container as described in the README
- **THEN** the recipient, subject and body of the reminder appear in `docker compose logs`

### Requirement: No secrets in the repository
The compose setup SHALL work without any secret supplied by the reviewer. Any credential in the repository MUST be a clearly marked demo value for local use, and real keys (such as `config/master.key`) MUST stay out of the repository and out of the image.

#### Scenario: No key files needed
- **GIVEN** a checkout without `config/master.key`
- **WHEN** the reviewer runs `docker compose up`
- **THEN** the application starts

### Requirement: Compose start is verified by CI
The continuous integration pipeline SHALL build the image, start the compose stack, wait until it is healthy and check the API, so that a broken Docker setup fails the pull request.

#### Scenario: CI smoke check
- **WHEN** a pull request is opened or updated
- **THEN** the pipeline starts the stack, requests `/up`, `/books` and `/readers`, and fails if any is not 200 or if the demo data is missing

### Requirement: README for the reviewer
The repository SHALL contain a `README.md` that explains how to start the application, shows a worked example of the main flow (borrow, see the history, return, delete), lists the endpoints and error format, and describes the key design decisions, known limitations and ideas for improvement.

#### Scenario: Reviewer follows the README
- **GIVEN** a reviewer who has only Docker and the README
- **WHEN** they follow the quick start and the worked example
- **THEN** every command in the example works as written against the running stack
