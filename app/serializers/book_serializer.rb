# `history: true` adds the full borrowing history, newest first (the details view).
class BookSerializer
  def initialize(book, history: false)
    @book = book
    @history = history
  end

  def as_json(*)
    json = {
      id: @book.id,
      serial_number: @book.serial_number,
      title: @book.title,
      author: @book.author,
      status: @book.status,
      current_borrowing: current_borrowing
    }
    json[:borrowings] = borrowings_history if @history
    json.as_json
  end

  private

  def current_borrowing
    borrowing = @book.current_borrowing
    return unless borrowing

    {
      borrowed_at: borrowing.borrowed_at,
      due_on: borrowing.due_on,
      reader: ReaderSummarySerializer.new(borrowing.reader)
    }
  end

  def borrowings_history
    @book.borrowings
         .includes(:reader)
         .order(borrowed_at: :desc)
         .map { |borrowing| BorrowingSerializer.new(borrowing) }
  end
end
