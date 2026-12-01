# Design

## Context

The app ships a Rails-generated production `Dockerfile` (multi-stage, runs `./bin/rails server`) and `bin/docker-entrypoint` (runs `db:prepare` before the server). Observed constraints in the current production setup:

- `config/environments/production.rb` sets `assume_ssl` and `force_ssl`: plain `http://localhost:3000` would redirect to HTTPS.
- `config/database.yml` production has four databases (primary, cache, queue, cable) with no host and a password from `LIBRARY_APP_DATABASE_PASSWORD`; `DATABASE_URL` would only configure the primary one.
- A secret key must come from `config/master.key` (gitignored) or `SECRET_KEY_BASE`.
- Solid Queue runs inside Puma only when `SOLID_QUEUE_IN_PUMA` is set; the daily reminder job is registered in `config/recurring.yml` under `production`.
- `db:prepare` on a fresh primary database also loads `db/seeds.rb`: here that is wanted (demo data).

See `proposal.md` for scope.

## Goals / Non-Goals

**Goals:**
- `docker compose up` works from a clean checkout, without any manual step.
- The same image path is exercised by CI, so it cannot silently rot.

**Non-Goals:**
- A production-grade deployment (TLS, secret rotation, separate workers).

## Decisions

- **Two services, one image.** `db`: `postgres:17`, `POSTGRES_USER=library_app`, a demo password, named volume `postgres_data`, `pg_isready` healthcheck. `web`: `build: .`, port `3000:3000`, `depends_on: db: condition: service_healthy`, healthcheck `curl -f http://localhost:3000/up` (curl is already in the image). `POSTGRES_USER=library_app` makes that role a superuser, which `db:prepare` needs to create the four databases.
- **Environment lives in `docker-compose.yml`**, no `.env` file: `RAILS_ENV=production` (from the image), `SECRET_KEY_BASE` (a clearly commented demo value), `DB_HOST=db`, `LIBRARY_APP_DATABASE_PASSWORD` (matching the db service), `SOLID_QUEUE_IN_PUMA=true`, `RAILS_LOG_TO_STDOUT` is already on in production.
  *Alternative:* `.env.example` the reviewer must copy. Rejected: violates "`docker compose up` just works".
- **Database config:** `config/database.yml` default block gets `host: <%= ENV["DB_HOST"] %>` (empty locally, so development and test keep using the local socket) and production reads username and password from the environment with the current names as defaults. All four production databases share the primary's connection settings, as today.
- **SSL toggle:** `config.force_ssl` and `config.assume_ssl` follow `ENV.fetch("FORCE_SSL", "true") != "false"`: production is secure by default and SSL is disabled only explicitly. `docker-compose.yml` sets `FORCE_SSL: "false"` (commented: the demo has no TLS terminator).
- **Scheduler in Puma:** `SOLID_QUEUE_IN_PUMA=true` starts Solid Queue's supervisor inside the web process; with `recurring.yml` present it also starts the scheduler for the `due_reminders` entry. One container, no second command. To be confirmed in the real container: `SolidQueue::RecurringTask` contains `due_reminders`.
  *Alternative:* a separate `worker` service running `bin/jobs`. Rejected for a demo: more moving parts for no benefit.
- **Entrypoint** stays: `db:prepare` runs when the command is the Rails server, which creates the databases, loads the schemas and, on the fresh primary database, the seeds. The `depends_on` healthcheck handles the database start-up delay.
- **Secrets:** `config/master.key` stays gitignored and in `.dockerignore`; the demo `SECRET_KEY_BASE` and DB password are documented as local-only demo values.
- **CI job `docker`:** `docker compose up -d --build --wait` (uses the healthchecks), then `curl` checks for `/up`, `/books` (five books, no redirect over plain HTTP) and `/readers` (three readers), a reminder check (a borrowing due in three days, `DueRemindersJob.perform_later`, then a bounded retry loop grepping `docker compose logs web` for the subject), print `docker compose logs` on failure, `docker compose down -v` at the end. Runs on `pull_request` and `main` pushes.
- **README:** sections: what it is; quick start (`docker compose up`, `down -v` to reset); worked example with `curl` (list seeded books and readers, borrow with a card number, show the book with history, return, delete); how to trigger the reminders by hand (`docker compose exec web bin/rails runner 'DueRemindersJob.perform_later'`, executed by the Solid Queue worker in the web container) and read them with `docker compose logs web`; `perform_now` prints only to the exec's own terminal, not to the container logs; endpoint table and error format; design decisions (UUID keys, derived status, partial unique index and row lock, catch-up reminders, log delivery); known limitations (no auth by design, no pagination, UTC dates, at-least-once reminders, delete removes history); local development without Docker (`bin/setup`, `bin/ci`); link to `docs/improvements.md`.
- **Docs:** `docs/architecture.md` gets a short "Running" note pointing to the README.

## Risks / Trade-offs

- [Docker is not installed on the author's machine at planning time] → the user installs it before implementation; CI also verifies the stack, so a regression cannot slip through.
- [The generated Dockerfile was never run] → the first real build may need small fixes (apt packages, bootsnap, user permissions); tasks include a from-scratch run.
- [Demo secrets in the repository] → clearly marked, local-only; no real secret is committed.
- [Scheduler inside the web process] → a web restart restarts the scheduler; acceptable for a demo, noted in the README.
- [Seeds also load on a fresh production-like database] → intended for the demo; noted in the README so nobody expects a blank database.
