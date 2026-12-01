class ReadersController < ApplicationController
  # Two simultaneous registrations with the same email both pass the uniqueness validation; the
  # unique index rejects the second. The card number cannot collide: the system assigns it.
  rescue_from ActiveRecord::RecordNotUnique do
    render_error :unprocessable_content, "validation_failed", "Validation failed",
                 details: { email: [ "has already been taken" ] }
  end

  def index
    render json: Reader.order(:card_number)
  end

  def show
    render json: Reader.find(params[:id])
  end

  def create
    render json: Reader.create!(reader_params), status: :created
  end

  private

  def reader_params
    params.expect(reader: [ :first_name, :last_name, :email ])
  end
end
