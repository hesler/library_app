# Testing

## Kinds of tests

| What | Where | Notes |
|---|---|---|
| Models | `spec/models/` | Validations, scopes, associations |
| Services | `spec/services/` | With the database |
| Jobs and mailers | `spec/jobs/`, `spec/mailers/` | Use `ActiveJob::TestHelper` / `travel_to` for dates |
| Requests | `spec/requests/` | Main API tests: status, JSON body, side effects |
| Seeds | `spec/db/` | Idempotency and validity of `db/seeds.rb` |

## Rules

- TDD: red test, minimal code, refactor.
- A test describes behavior ("when the book is already borrowed it returns 409"), not implementation.
- Every OpenSpec scenario has at least one test.
- Keep FactoryBot factories small and minimal; case-specific data belongs in the test.
- A test does not depend on order or on global state; freeze time with `travel_to` instead of using the real clock.
- No `sleep`.
