# Renders exceptions raised before or outside a controller action (unknown
# routes, malformed JSON bodies, unexpected errors) in the standard error format.
class ErrorsController < ApplicationController
  ERRORS = {
    400 => [ :bad_request, "bad_request", "Bad request" ],
    404 => [ :not_found, "not_found", "Route not found" ]
  }.freeze
  FALLBACK = [ :internal_server_error, "internal_server_error", "Internal server error" ].freeze

  def show
    render_error(*ERRORS.fetch(request.path_parameters[:status].to_i, FALLBACK))
  end
end
