# Design

## Context

Response shapes today come from `as_json` overrides: `Book#as_json` (options `history:`, helper `current_borrowing_json` hiding the reader's email), `Borrowing#as_json` (reader via `include:` with `methods: :full_name`) and `Reader#as_json`. Controllers call `render json: record` (`BooksController` index/show/create/borrow/return_book, `ReadersController` index/show/create), and `show` passes `history: true` through the render options. `index` and `show` preload `current_borrowing: :reader`. See `proposal.md` for scope.

## Goals / Non-Goals

**Goals:**
- Each response shape is one small class that can be read and tested in isolation.
- Models carry data rules only.
- Identical JSON before and after, including key order.

**Non-Goals:**
- Any change of the API; a general serialization framework.

## Decisions

- **Plain classes, no gem, no base class:** each serializer has `initialize(record)` and `as_json(*)` returning a string-keyed hash. Because `render json:` and `to_json` call `as_json`, a serializer instance can be passed to `render json:` directly; collections are `records.map { |r| XSerializer.new(r) }`. Rejected: a gem or a shared base class, which this size of API does not need.
- **Classes and fields (key order is the contract):**
  - `ReaderSerializer`: `id, card_number, first_name, last_name, email, full_name` (current order: attributes, then the `full_name` method).
  - `ReaderSummarySerializer`: `id, card_number, first_name, last_name, full_name` (no email; used for a book's `current_borrowing`).
  - `BorrowingSerializer`: `id, borrowed_at, due_on, returned_at, reader` (full reader). Used by `borrow` and `return_book` responses and by the book history.
  - `BookSerializer.new(book, history: false)`: `id, serial_number, title, author, status, current_borrowing` (`null` or `borrowed_at, due_on, reader` summary), plus `borrowings` only with `history: true`, newest first with the full reader.
  Timestamps keep going through `as_json` so their format stays the one Rails already produces.
- **`status` stays in `Book`:** it is a derived domain value used by the model, the serializer only reads it.
- **History ordering and preload:** `borrowings.includes(:reader).order(borrowed_at: :desc)` moves into `BookSerializer` (it is presentation of the history; no new query compared with today). Controller preloads of `current_borrowing: :reader` stay.
- **Controllers:** `render json: BookSerializer.new(book, history: true)` and similar; status codes unchanged. No `render` options hack any more.
- **Tests:** request specs are NOT edited and must pass as they are; they are the behavior guard. The `#as_json` examples in the three model specs move to `spec/serializers/*_spec.rb` (same expectations, including key order via `keys`/`eq` on arrays where it matters).
- **Real-stack equivalence check (verification, not committed):** run the app from `origin/main` (git worktree) and from the branch against separate databases seeded identically (books available/borrowed/with history, readers), call every endpoint with `curl` and `diff` the raw response bodies. Expect no differences except ids/timestamps, which are made equal by the seed script or normalized.

## Risks / Trade-offs

- [Key order or a field silently changes] → serializer specs assert exact key arrays, plus the byte-level diff against `origin/main`.
- [N+1 queries on `GET /books`] → preloads stay in the controller; the serializer reads only `current_borrowing` and its reader; checked in the log during the equivalence run.
- [Three reader-shaped classes look like duplication] → two tiny classes, one of them the full variant delegating nothing; clearer than option flags, and the email exposure rule becomes explicit.
