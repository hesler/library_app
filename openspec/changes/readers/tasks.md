# Tasks

## 1. Reader model

- [x] 1.1 Generate the `readers` migration and `Reader` model (UUID key; `card_number`, `full_name`, `email` NOT NULL; unique indexes on `card_number` and `email`; check constraint on the card number format). Verify: `bin/rails db:migrate` runs and `db/schema.rb` shows the table, indexes and constraint.
- [x] 1.2 Model specs: card number format and uniqueness, full name presence, email format, email normalization (trim, downcase) and case-insensitive uniqueness, DB unique indexes and the check constraint (direct insert bypassing validations is rejected), `as_json` shape. Verify: `bin/rspec spec/models/reader_spec.rb` is green (written first, red before the code).
- [x] 1.3 Add a `Reader` factory with unique card numbers and emails. Verify: `build(:reader)` is valid in the model spec.

## 2. Endpoints

- [x] 2.1 `POST /readers` with 201 (UUID id, normalized email, supplied id ignored), 422 (format, duplicate card number, duplicate email in different case, invalid email, missing fields, and the unique-index race for each index) and 400 (empty body). Verify: matching request-spec scenarios in `spec/requests/readers_spec.rb` pass.
- [x] 2.2 `GET /readers` ordered by card number, including the empty case. Verify: matching request-spec scenarios pass.
- [x] 2.3 `GET /readers/:id` with 200, 404 and malformed id (404). Verify: matching request-spec scenarios pass.

## 3. Seed data

- [ ] 3.1 Idempotent `db/seeds.rb`: 3 readers and 5 books. Verify: a spec runs the seed twice (`Rails.application.load_seed`) and counts stay at 3 readers and 5 books; `bin/rails db:seed` works on the development database.

## 4. Docs and wrap-up

- [ ] 4.1 Update IMP-002 in `docs/improvements.md` (card number part done in this change, books part remains). Verify: the entry reads accurately.
- [ ] 4.2 Run the full suite and linters. Verify: `bin/ci` passes.
