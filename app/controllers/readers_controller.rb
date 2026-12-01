class ReadersController < ApplicationController
  UNIQUE_INDEX_FIELDS = {
    "index_readers_on_card_number" => :card_number,
    "index_readers_on_email" => :email
  }.freeze

  rescue_from ActiveRecord::RecordNotUnique do |error|
    field = unique_violation_field(error)
    raise error unless field

    render_error :unprocessable_content, "validation_failed", "Validation failed",
                 details: { field => [ "has already been taken" ] }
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
    params.expect(reader: [ :card_number, :first_name, :last_name, :email ])
  end

  # The field comes from the violated index, found in the PG diagnostics or the message.
  def unique_violation_field(error)
    index = error.cause.try(:diag).try(:constraint_name) ||
            UNIQUE_INDEX_FIELDS.keys.find { |name| error.message.include?(name) }
    UNIQUE_INDEX_FIELDS[index]
  end
end
