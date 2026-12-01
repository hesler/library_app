# Proposal

## Why

The task's one hard delivery criterion is that `docker compose up` results in a working application backed by PostgreSQL, plus a short README for the reviewer. The app runs in development and tests today, but nothing packages it: the generated production setup expects HTTPS, a secret, a multi-database PostgreSQL and a job scheduler, none of which exist in a fresh container.

## What Changes

- `docker-compose.yml` with two services: `db` (PostgreSQL 17 with a healthcheck and a persistent volume) and `web` (the app image, port 3000, healthcheck on `/up`).
- The container prepares its databases on start and loads the demo data on a fresh database; no manual step, no env file.
- The job scheduler runs inside the app container (Solid Queue in Puma), so the daily reminder job really runs under `docker compose up`.
- Production configuration made container-friendly: database host and credentials from the environment, SSL enforcement off unless enabled by an environment variable, a demo secret in the compose file.
- A CI job that builds the image, starts the compose stack, waits for it to become healthy and checks the API.
- A real `README.md`: how to run, a worked API example, endpoint reference, design decisions, known limitations, link to the improvements backlog.

## Capabilities

### New Capabilities
- `delivery`: The application can be started from a clean checkout with one command and is documented for a reviewer.

### Modified Capabilities
<!-- none: no API behavior changes -->

## Impact

- New files: `docker-compose.yml`, CI job, rewritten `README.md`.
- Changed: `config/database.yml` (production host/credentials from env), `config/environments/production.rb` (SSL toggle), `Dockerfile`/entrypoint only if the build needs it.
- No new gems and no API changes.
- Closes the loose end from `due-reminders`: the scheduler runs under compose.

## Out of Scope

- A production deployment, TLS termination, secrets management, multi-container scaling.
- A separate worker container (the scheduler runs in the web process; revisit if the load requires).
- Kamal and other deployment tooling.
- Any change to the API or domain behavior.
