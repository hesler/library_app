class BooksController < ApplicationController
  rescue_from Books::AlreadyBorrowed do
    render_error :conflict, "book_already_borrowed", "Book is already borrowed"
  end

  rescue_from Books::NotBorrowed do
    render_error :conflict, "book_not_borrowed", "Book is not borrowed"
  end

  rescue_from Books::Borrowed do
    render_error :conflict, "book_borrowed", "Book is borrowed and cannot be deleted"
  end

  rescue_from Books::ReaderNotFound do
    render_error :not_found, "reader_not_found", "Reader not found"
  end

  def index
    render json: Book.includes(current_borrowing: :reader).order(:serial_number).map { |book| BookSerializer.new(book) }
  end

  def show
    render json: BookSerializer.new(Book.includes(current_borrowing: :reader).find(params[:id]), history: true)
  end

  def create
    render json: BookSerializer.new(Book.create!(book_params)), status: :created
  end

  def destroy
    book = Book.find(params[:id])
    book.with_lock do
      raise Books::Borrowed if book.borrowings.open.exists?

      book.destroy!
    end
    head :no_content
  end

  def borrow
    borrowing = Books::Borrow.call(book: Book.find(params[:id]), card_number: params.expect(:card_number))
    render json: BorrowingSerializer.new(borrowing), status: :created
  end

  def return_book
    render json: BorrowingSerializer.new(Books::Return.call(book: Book.find(params[:id])))
  end

  private

  def book_params
    params.expect(book: [ :title, :author ])
  end
end
