module Books
  class Return
    def self.call(...) = new(...).call

    def initialize(book:)
      @book = book
    end

    def call
      @book.with_lock do
        borrowing = @book.borrowings.open.first or raise NotBorrowed
        borrowing.update!(returned_at: Time.current)
        borrowing
      end
    end
  end
end
