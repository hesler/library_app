# Library App

A small Rails API for library staff. It keeps track of books and readers, lets a reader borrow a book for 30 days, returns it, and emails reminders (three days before the due date and on the due date). There is no real mail server: reminders are written to the application log.

Stack: Ruby 3.4, Rails 8.1 (API mode), PostgreSQL, Solid Queue, RSpec. Delivery: Docker Compose.

## Quick start

You need Docker only.

```sh
docker compose up
```

The first start builds the image, creates the databases and loads demo data (3 readers, 5 books). When the log shows the Puma server listening, the API is at `http://localhost:3000` (health check: `curl -i http://localhost:3000/up`).

Stop it with Ctrl+C (or `docker compose stop`); `docker compose start` (or `up` again) brings it back with your data, which lives in a named volume. To throw everything away, including the database, and start from the demo data again:

```sh
docker compose down -v
```

The commands below assume the stack is running in another terminal (or was started with `docker compose up -d --wait`).

## Worked example

Demo data: readers with card numbers `100001` (Anna Nowak), `100002`, `100003`; books with serial numbers `200001` (Dune) to `200005`. Ids are UUIDs, so first look them up.

List the books and the readers:

```sh
curl -s http://localhost:3000/books
curl -s http://localhost:3000/readers
```

Pick the id of "Dune" (serial number `200001`) from the list. This snippet needs no `jq`:

```sh
BOOK_ID=$(curl -s http://localhost:3000/books | grep -o '"id":"[^"]*","serial_number":"200001"' | cut -d'"' -f4)
echo "$BOOK_ID"
```

Borrow it with Anna's card number. The due date is 30 days from now:

```sh
curl -s -X POST http://localhost:3000/books/$BOOK_ID/borrow \
  -H 'Content-Type: application/json' -d '{"card_number": "100001"}'
```

Show the book. It is now `borrowed`, with the current borrowing and the full history (newest first):

```sh
curl -s http://localhost:3000/books/$BOOK_ID
```

Borrowing it again is refused with `409 book_already_borrowed`:

```sh
curl -s -i -X POST http://localhost:3000/books/$BOOK_ID/borrow \
  -H 'Content-Type: application/json' -d '{"card_number": "100002"}'
```

Return it, then delete it. A borrowed book cannot be deleted (`409 book_borrowed`); a returned one can, and its history goes with it:

```sh
curl -s -X POST http://localhost:3000/books/$BOOK_ID/return
curl -s -i -X DELETE http://localhost:3000/books/$BOOK_ID
```

Create a new book and a reader. You do not send a serial or card number: the system assigns it and returns it in the response.

```sh
curl -s -X POST http://localhost:3000/books \
  -H 'Content-Type: application/json' \
  -d '{"book": {"title": "Hyperion", "author": "Dan Simmons"}}'
curl -s -X POST http://localhost:3000/readers \
  -H 'Content-Type: application/json' \
  -d '{"reader": {"first_name": "Ewa", "last_name": "Zielinska", "email": "ewa.zielinska@example.com"}}'
```

Serial numbers start at `200001` and card numbers at `100001`, both six digits and increasing. A number is never reused (not even after a delete), cannot be changed, and a `serial_number` or `card_number` in the request body is ignored. On a fresh database the demo data takes `200001`-`200005` and `100001`-`100003`, so the new book above gets `200006` and the new reader `100004`.

### Reminders

The scheduler runs inside the web container and enqueues `DueRemindersJob` every day at 08:00 UTC. To see it work now, make a borrowing that is due in three days (borrowed 27 days ago) and run the job:

```sh
docker compose exec web bin/rails runner '
  Borrowing.create!(book: Book.find_by!(serial_number: "200002"),
                    reader: Reader.find_by!(card_number: "100002"),
                    borrowed_at: 27.days.ago)'
docker compose exec web bin/rails runner 'DueRemindersJob.perform_later'
```

The Solid Queue worker in the web container picks the job up within a few seconds (if the next command prints nothing, wait a moment and repeat it). Read the "email" (recipient, sender, subject and body) in the container log:

```sh
docker compose logs web | grep -A 8 'Email to:'
```

`DueRemindersJob.perform_now` runs the job in the `exec`ed process instead, so its output appears only in your terminal and not in `docker compose logs`. Running the job again does not send the same reminder twice. The log lines contain reader names and email addresses: fine for demo data, but personal data in logs would need care in a real deployment.

## API reference

| Method and path | Purpose | Success |
|---|---|---|
| `GET /up` | Health check | 200 |
| `GET /books` | List books with `status` (`available` / `borrowed`) and `current_borrowing`, ordered by serial number | 200 |
| `GET /books/:id` | One book with the full borrowing history, newest first | 200 |
| `POST /books` | Create a book: `{"book": {"title", "author"}}`; the response carries the assigned `serial_number` | 201 |
| `DELETE /books/:id` | Delete a book that is not borrowed (history is deleted with it) | 204 |
| `POST /books/:id/borrow` | Borrow: `{"card_number": "100001"}` | 201 |
| `POST /books/:id/return` | Return the book | 200 |
| `GET /readers` | List readers, ordered by card number (each has `first_name`, `last_name` and the derived `full_name`) | 200 |
| `GET /readers/:id` | One reader (`first_name`, `last_name`, `full_name`) | 200 |
| `POST /readers` | Create a reader: `{"reader": {"first_name", "last_name", "email"}}`; the response carries the assigned `card_number` and includes `first_name`, `last_name` and `full_name` (`full_name` is derived and cannot be sent) | 201 |

### Errors

Every error has the same shape:

```json
{ "error": { "code": "book_already_borrowed", "message": "Book is already borrowed" } }
```

Validation errors (422) add `details` with the messages per field.

| Code | Status | When |
|---|---|---|
| `book_already_borrowed` | 409 | borrowing a book that is already borrowed |
| `book_not_borrowed` | 409 | returning a book that is not borrowed |
| `book_borrowed` | 409 | deleting a borrowed book |
| `reader_not_found` | 404 | borrowing with an unknown card number |
| `not_found` | 404 | unknown id or route |
| `validation_failed` | 422 | invalid book or reader (missing title, author, names or email) or an email already taken |
| `numbers_exhausted` | 503 | every book serial number or reader card number has been given out |
| `bad_request` | 400 | a required parameter is missing or the request body is malformed |

## Design decisions

- **UUID primary keys** everywhere, generated by PostgreSQL. Lists are ordered by serial or card number, never by id.
- **Status is derived, not stored.** A book is borrowed if and only if it has a borrowing with no `returned_at`. There is no status column that could drift out of sync.
- **Partial unique index plus row lock.** The database allows at most one open borrowing per book (unique index on `book_id` where `returned_at IS NULL`). Borrow, return and delete also lock the book row, so two concurrent requests get a clean `409` instead of a race.
- **Numbers come from a counter table.** Book serial numbers and reader card numbers are assigned by the system from `number_sequences` (one atomic upsert), so they are unique by construction and concurrent requests never collide. PostgreSQL sequences were not used because `db/schema.rb` cannot store them (see [docs/architecture.md](docs/architecture.md)).
- **Business operations are service objects** (`Books::Borrow`, `Books::Return`); controllers stay thin and models hold the data rules. See [docs/architecture.md](docs/architecture.md).
- **Catch-up reminders.** The job selects by state, not by "exactly three days from now": a reminder is sent for every open borrowing that is due within three days (or overdue) and has not been reminded yet, and the sent time is stored per reminder. A missed run is therefore made up on the next one, and each reminder is sent once.
- **Log delivery.** Mail goes through a small Action Mailer delivery method that writes sender, recipient, subject and body to the log (control characters are stripped so user input cannot forge log lines). Swapping in SMTP is a configuration change.
- **Scheduler inside the web process.** `SOLID_QUEUE_IN_PUMA=true` runs Solid Queue in Puma, so `docker compose up` needs just two containers. Restarting the web container restarts the scheduler.

## Known limitations

- **No authentication or authorization.** Out of scope for the task: anyone who can reach the API can do everything.
- **No pagination.** `GET /books` and `GET /readers` return every row ([IMP-001](docs/improvements.md)).
- **Due dates are computed in UTC.** `Date.current` is the UTC date, so around midnight a reader in another time zone may see the due date shift by a day.
- **Reminders are at-least-once.** If the process dies after the "email" is written but before the sent time is saved, the reminder is repeated.
- **Deleting a returned book deletes its borrowing history.**
- **Number capacity and the counter table.** Numbers have six digits, so there is room for about 800 000 books (`200001`-`999999`) and about 900 000 readers (`100001`-`999999`); beyond that creation is refused with 503 `numbers_exhausted` and nothing is created. Never truncate or empty `number_sequences`: numbering would restart and creations would fail on the unique indexes.
- **Demo secrets are for the demo only.** `docker-compose.yml` contains a demo `SECRET_KEY_BASE` and database password. In production HTTPS is forced by default; the compose demo turns it off with `FORCE_SSL=false` because it has no TLS terminator. A fresh database always gets the demo data.

More ideas that were left out on purpose are in [docs/improvements.md](docs/improvements.md).

## Local development without Docker

Needs Ruby 3.4 and a local PostgreSQL.

```sh
bin/setup        # install gems, create and seed the databases, start the server
bin/rspec        # tests
bin/ci           # tests, RuboCop, Brakeman and bundler-audit, same as CI
```

Outside production nothing runs the scheduler; run the job by hand with `bin/rails runner "DueRemindersJob.perform_now"`.
