# Tasks

## 1. Migration and model

- [x] 1.1 Write the `SplitReaderFullName` migration as designed (add nullable columns, SQL backfill, NOT NULL, drop `full_name`; reversible `down`) and regenerate `db/schema.rb`. Verify on a scratch database prepared with the OLD schema (`TEST_DB_SUFFIX=_mig` or a throwaway development database, then drop it): insert readers named `Anna Nowak`, `Anna Maria Nowak`, `Madonna`, `  Jan   Kowalski `, migrate up and check the resulting `first_name`/`last_name` for each (`Anna`/`Maria Nowak`, `Madonna`/`Madonna`, `Jan`/`Kowalski`), then `db:rollback` and check `full_name` is restored as `first last`, then migrate up again; the regenerated `db/schema.rb` matches the committed one.
- [x] 1.2 Update `Reader`: validations and `squish` normalization for both names, derived `full_name`, `as_json` with the three name fields. Verify (written first, red before): model specs for presence of each name, normalization (trim and inner whitespace), `full_name` derivation, `as_json` keys.
- [x] 1.3 Update the `Reader` factory and `db/seeds.rb` to the new fields. Verify: `build(:reader)` is valid, and the seeds spec still passes (3 readers, 5 books, idempotent).

## 2. API

- [x] 2.1 `ReadersController` params and the nested reader JSON in `Borrowing#as_json` and `Book#as_json` (`current_borrowing` keeps hiding the email). Verify (written first): request specs for every scenario of the readers delta (registration with names and derived full name, names normalized, missing first name / blank last name / blank email naming each field, full name alone rejected with 422 naming `first_name` and `last_name`, list and show fields), and updated books/borrowing request specs (nested reader fields).
- [x] 2.2 Reminder emails and previews still greet the reader by full name. Verify: mailer, log delivery and job specs pass with the new factory (text unchanged: `Hello Anna Nowak,`).

## 3. Docs and wrap-up

- [ ] 3.1 Update README (the `POST /readers` example and the endpoint table; every README command touched must be run against the Docker stack, which has to be rebuilt so the migration runs on the existing demo database volume as well as on a fresh one) and `docs/architecture.md`. Verify: `docker compose up --build -d --wait` on a volume created BEFORE the change (start the old image, keep the volume, rebuild) migrates the demo readers to the new columns, `GET /readers` shows `first_name`, `last_name` and `full_name`; a fresh `down -v` start does too; then `docker compose down -v`.
- [ ] 3.2 Run the full suite and linters from a fresh test database. Verify: `bin/ci` passes and the CI `docker` job stays green.
