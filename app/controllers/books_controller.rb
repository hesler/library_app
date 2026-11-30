class BooksController < ApplicationController
  rescue_from ActiveRecord::RecordNotUnique do
    render_error :unprocessable_content, "validation_failed", "Validation failed",
                 details: { serial_number: [ "has already been taken" ] }
  end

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
    render json: Book.includes(current_borrowing: :reader).order(:serial_number)
  end

  def show
    render json: Book.includes(current_borrowing: :reader).find(params[:id]), history: true
  end

  def create
    render json: Book.create!(book_params), status: :created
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
    render json: borrowing, status: :created
  end

  def return_book
    render json: Books::Return.call(book: Book.find(params[:id]))
  end

  private

  def book_params
    params.expect(book: [ :serial_number, :title, :author ])
  end
end
