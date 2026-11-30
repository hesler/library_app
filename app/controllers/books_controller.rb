class BooksController < ApplicationController
  rescue_from ActiveRecord::RecordNotUnique do
    render_error :unprocessable_content, "validation_failed", "Validation failed",
                 details: { serial_number: [ "has already been taken" ] }
  end

  def index
    render json: Book.order(:serial_number)
  end

  def show
    render json: Book.find(params[:id])
  end

  def create
    render json: Book.create!(book_params), status: :created
  end

  def destroy
    Book.find(params[:id]).destroy!
    head :no_content
  end

  private

  def book_params
    params.expect(book: [ :serial_number, :title, :author ])
  end
end
