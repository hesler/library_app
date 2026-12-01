require "rails_helper"

RSpec.describe "Book row lock in borrow and return", :concurrency do
  include ConcurrencyHelper

  let!(:book) { create(:book) }
  let!(:reader) { create(:reader) }

  def borrow
    Books::Borrow.call(book: Book.find(book.id), card_number: reader.card_number)
  end

  describe "Books::Borrow" do
    # The holder takes FOR NO KEY UPDATE, what a plain UPDATE of the row takes. It conflicts with
    # the FOR UPDATE of `with_lock` but not with the FOR KEY SHARE that inserting a borrowing takes
    # through the foreign key, so only a real `with_lock` makes the borrower wait. A FOR UPDATE
    # holder would block the insert itself and the example would pass without the lock.
    it "waits while another transaction holds the book lock and succeeds after it is released" do
      holder, release = hold_row_lock(book, "FOR NO KEY UPDATE")
      borrower = in_thread { borrow }

      expect(borrower.join(0.5)).to be_nil

      release << :go
      result_of(holder)
      expect(result_of(borrower)).to be_a(Borrowing)
      expect(Borrowing.where(book_id: book.id, returned_at: nil).count).to eq(1)
    end

    # An outcome check. The partial unique index also yields exactly one success without the lock,
    # so the example above is what proves the lock.
    it "gives exactly one success when borrowed in parallel" do
      results = run_in_parallel { borrow }

      expect(results.grep(Borrowing).size).to eq(1)
      expect(results.grep(Books::AlreadyBorrowed).size).to eq(workers - 1)
      expect(Borrowing.where(book_id: book.id, returned_at: nil).count).to eq(1)
    end

    # Guards against a failed borrow leaving the book stuck (lock or transaction leaked when it
    # raises inside the locked block). It does not prove that `with_lock` exists; the examples
    # above do.
    it "releases the lock when it raises inside it, so the next operation proceeds" do
      create(:borrowing, book: book, reader: reader)

      expect { result_of(in_thread { borrow }) }.to raise_error(Books::AlreadyBorrowed)

      returned = result_of(in_thread { Books::Return.call(book: Book.find(book.id)) })
      expect(returned.returned_at).to be_present
    end
  end

  describe "Books::Return" do
    it "gives exactly one success when returned in parallel" do
      create(:borrowing, book: book, reader: reader)

      results = run_in_parallel { Books::Return.call(book: Book.find(book.id)) }

      expect(results.grep(Borrowing).size).to eq(1)
      expect(results.grep(Books::NotBorrowed).size).to eq(workers - 1)
      expect(Borrowing.where(book_id: book.id, returned_at: nil)).to be_empty
    end
  end
end
