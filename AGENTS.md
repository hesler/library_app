# AGENTS.md

Library App is a small Rails API for library staff: it tracks books, readers, borrowings and sends due-date reminders. It is also a recruitment task (`recruitment_task.pdf`), so simplicity and readability matter more than architecture. This file is the instruction set for every AI agent working in this repo.

## Language

Everything in this repository is written in English: code, comments, docs, specs, skills, agent definitions, commit messages, PR titles and descriptions. The user chats with agents in Polish, but nothing Polish goes into the repo.

## Stack

Ruby 3.4 / Rails 8.1 (API mode), PostgreSQL, Solid Queue (recurring jobs), RSpec + FactoryBot, Docker Compose for delivery.

## Environment

- Before working: `source ~/.rvm/scripts/rvm && rvm use` (the `rails` shell alias does not work in scripts; use `bin/rails`).
- OpenSpec CLI needs Node 22: `nvm use 22`.
- Database: PostgreSQL on localhost:5432 (Homebrew). Docker is used for delivery and for verifying `docker compose up`.

## Commands

| What | Command |
|---|---|
| All checks (same as CI) | `bin/ci` |
| Tests | `bin/rspec` / `bin/rspec spec/path_spec.rb:LINE` |
| Style | `bin/rubocop -a` |
| Security | `bin/brakeman`, `bin/bundler-audit` |
| Server | `bin/rails server` |

Never run two rspec processes against the same test database: the concurrency specs commit data. To run in parallel (for example reviewers), give each process its own database: `TEST_DB_SUFFIX=_x RAILS_ENV=test bin/rails db:create db:schema:load && TEST_DB_SUFFIX=_x bin/rspec`, and drop it afterwards with `TEST_DB_SUFFIX=_x RAILS_ENV=test bin/rails db:drop`.

A task is done only when `bin/ci` passes.

## Architecture

Idiomatic Rails, kept deliberately small. See `docs/architecture.md`.

- Models (`app/models`) hold data rules: validations, associations, scopes.
- Controllers (`app/controllers`) are thin: parse params, call a model or service, render JSON.
- Operations that span several records or have business rules (borrow, return) are service objects in `app/services`, one public `call`.
- Background work (due-date reminders) is a job in `app/jobs`, scheduled in `config/recurring.yml`; mails are in `app/mailers`.
- Errors are rendered as JSON with a stable shape (see `docs/architecture.md`).
- No authentication or authorization (out of scope for the task); mention it in the README as a known limitation.

## Testing

TDD: failing test first, then code. Rules: `docs/testing.md`.

## Skills

Project-scoped plugins are declared in `.claude/settings.json`: `superpowers` and `mattpocock-skills`. OpenSpec skills (`openspec-propose`, `openspec-apply-change`, `openspec-archive-change`, `openspec-explore`, ...) live in `.agents/skills/` and `.claude/skills/`.

Default flow for a change: `openspec-propose` (spec, design, tasks) → `/deliver <change>`.

## Agents

Defined in `.claude/agents/`. `/deliver <change>` (`.claude/commands/deliver.md`) orchestrates them.

| Agent | Role | Edits code |
|---|---|---|
| `implementer` | Implements OpenSpec tasks and fix lists, test-first | yes |
| `review-consistency` | Read-only: diff matches the spec, conventions, test quality | no |
| `review-quality` | Read-only: security and performance of the diff | no |
| `local-tester` | Runs the API locally and checks scenarios with `curl` and logs | no |
| `pr-babysitter` | Reads CI, conflicts and comments via `gh`, judges merge readiness, produces a fix list | no |

Subagents cannot spawn subagents, so orchestration stays in the main session.

## Workflow

- System behavior is described by OpenSpec (`openspec/`). Do not implement a feature without a change/spec; the spec is the source of truth and `tasks.md` is the list of steps.
- Work on a branch, never directly on `main`. One OpenSpec change = one branch = one PR.
- Ideas and review findings that are out of scope go to `docs/improvements.md` (IMP-NNN entries), not into PR descriptions only. `/deliver` adds them in the same PR.
- Merge only after green CI and only on an explicit instruction from the user.
- Never commit secrets (`config/*.key`, `.env`).

## Do not

- Disable RuboCop/Brakeman rules to get code through.
- Add gems without a justification in the PR.
- Over-engineer: no layers, abstractions or patterns the task does not need.
