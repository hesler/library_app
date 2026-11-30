module Books
  class Borrow
    def self.call(...) = new(...).call

    def initialize(book:, card_number:)
      @book = book
      @card_number = card_number
    end

    def call
      reader = Reader.find_by(card_number: @card_number) or raise ReaderNotFound

      @book.with_lock do
        raise AlreadyBorrowed if @book.current_borrowing

        @book.borrowings.create!(reader: reader, borrowed_at: Time.current)
      end
    rescue ActiveRecord::RecordNotUnique
      raise AlreadyBorrowed
    end
  end
end
