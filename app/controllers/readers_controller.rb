class ReadersController < ApplicationController
  # Two simultaneous registrations with the same email both pass the uniqueness validation; the
  # unique index rejects the second. Any other violated index is a real error and is re-raised.
  rescue_from ActiveRecord::RecordNotUnique do |error|
    index = error.cause.try(:diag).try(:constraint_name)
    raise error unless index == "index_readers_on_email" || (index.nil? && error.message.include?("index_readers_on_email"))

    render_error :unprocessable_content, "validation_failed", "Validation failed",
                 details: { email: [ "has already been taken" ] }
  end

  def index
    render json: Reader.order(:card_number).map { |reader| ReaderSerializer.new(reader) }
  end

  def show
    render json: ReaderSerializer.new(Reader.find(params[:id]))
  end

  def create
    render json: ReaderSerializer.new(Reader.create!(reader_params)), status: :created
  end

  private

  def reader_params
    params.expect(reader: [ :first_name, :last_name, :email ])
  end
end
