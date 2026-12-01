# Proposal

## Why

A reader's name is stored in one `full_name` column. Staff and the reminder emails sometimes need the parts (a greeting with the first name, sorting or searching by last name), and a single free-text field cannot give them reliably. Splitting the name into `first_name` and `last_name` fixes that at the source, while the API keeps returning a ready-made `full_name`.

## What Changes

- `readers` gets `first_name` and `last_name` (both required) instead of the `full_name` column.
- `full_name` is no longer stored: it is derived (`first_name`, a space, `last_name`) and returned next to both parts everywhere a reader appears in JSON.
- `POST /readers` takes `first_name` and `last_name`; a request with only `full_name` is rejected with 422. This breaks the request format, which is acceptable because the API has no clients yet.
- Names are stored trimmed with inner whitespace collapsed.
- New reversible migration that adds the columns, splits existing names and drops `full_name`.
- Seeds, README examples, the architecture note and all specs move to the new fields. The reminder email greeting stays as it is (`Hello Anna Nowak,`), now built from the derived `full_name`.

## Capabilities

### New Capabilities
<!-- none -->

### Modified Capabilities
- `readers`: registering takes first and last name; list and details return `first_name`, `last_name` and `full_name`.
- `borrowing`: the reader's data in the borrowing history includes the three name fields.
- `books`: the nested reader in `current_borrowing` includes the three name fields.

## Impact

- Table `readers` (new migration), `Reader` model, `ReadersController` params, `Book#as_json` and `Borrowing#as_json` (reader fields), mailer views (unchanged text, same method name), `db/seeds.rb`, factories and specs, README, `docs/architecture.md`.
- The migration needs a restart (stop-the-world deploy): it locks `readers` exclusively and the old code breaks once `full_name` is gone.
- No new gems. Existing databases (development, a Docker volume with demo data) are migrated by the new migration.

## Out of Scope

- Generating card numbers (the `generated-numbers` change follows).
- Moving JSON out of the models (the `json-serializers` change follows).
- Middle names, titles, name length limits (IMP-003), searching or sorting by name.
- Changing the greeting in the reminder emails to the first name only.
