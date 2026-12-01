# Tasks

## 1. Container-friendly production config

- [x] 1.1 `config/database.yml`: database host and production username/password from the environment (host empty by default so development and test are unchanged). Verify: `bin/ci` stays green and `RAILS_ENV=test bin/rails db:drop db:create db:schema:load && bin/rspec` passes.
- [x] 1.2 `config/environments/production.rb`: `force_ssl` / `assume_ssl` only when `FORCE_SSL=true`. Verify: a spec or a boot check shows `config.force_ssl` is false by default and true with the variable set (e.g. a subprocess `RAILS_ENV=production SECRET_KEY_BASE=x FORCE_SSL=true bin/rails runner`), and `bin/ci` is green.

## 2. Compose stack

- [x] 2.1 `docker-compose.yml` with the `db` and `web` services, healthchecks, volume and environment from the design. Verify (needs Docker): from a clean state `docker compose up --build -d --wait` brings both services to healthy, `curl -i http://localhost:3000/up` returns 200.
- [x] 2.2 Fix whatever the first real build/run shows (Dockerfile, entrypoint, permissions). Verify: `docker compose down -v && docker compose up --build -d --wait` works from scratch, twice in a row.
- [x] 2.3 Verify behavior in the running stack: `/books` returns 5 available books and `/readers` 3 readers over plain HTTP without redirect; `docker compose restart` keeps a borrowing and does not duplicate the demo data; `down -v` then `up` resets it; start with the database slower than the app (`docker compose up` right after a `down -v`) works. Verify: the commands and their output are recorded in the task notes of the implementer's report.
- [x] 2.4 Verify reminders in the stack: `SolidQueue::RecurringTask` contains `due_reminders` (`docker compose exec web bin/rails runner ...`); create a borrowing due in three days, run `docker compose exec web bin/rails runner "DueRemindersJob.perform_later"` (executed by the Solid Queue worker in the container), and read the payload with `docker compose logs web`. Verify: output recorded in the report. If the scheduler does not start under `SOLID_QUEUE_IN_PUMA`, fix the config (or fall back to a worker service and update the design).

## 3. CI

- [x] 3.1 Add the `docker` job to `.github/workflows/ci.yml` as designed (`up -d --build --wait`, curl checks for `/up`, `/books`, `/readers` including counts, logs on failure, `down -v`). Verify: the job passes on the pull request, and a deliberately broken check run locally (or the first failing push) shows it would fail.

## 4. Documentation

- [x] 4.1 Write `README.md` as designed, with every command verified against the running stack. Verify: the implementer copies each command from the README into a shell against the stack and they work as written.
- [x] 4.2 Add a short "Running" note to `docs/architecture.md` pointing to the README. Verify: the note is accurate.
- [x] 4.3 Run the full suite and linters. Verify: `bin/ci` passes.
