class ApplicationController < ActionController::API
  rescue_from ActiveRecord::RecordNotFound do
    render_error :not_found, "not_found", "Record not found"
  end

  rescue_from ActiveRecord::RecordInvalid do |error|
    render_error :unprocessable_content, "validation_failed", "Validation failed",
                 details: error.record.errors.to_hash
  end

  rescue_from ActiveRecord::RecordNotUnique do
    render_error :unprocessable_content, "validation_failed", "Validation failed",
                 details: { serial_number: [ "has already been taken" ] }
  end

  rescue_from ActionController::ParameterMissing do |error|
    render_error :bad_request, "bad_request", error.message
  end

  private

  def render_error(status, code, message, details: nil)
    body = { code: code, message: message }
    body[:details] = details if details
    render json: { error: body }, status: status
  end
end
