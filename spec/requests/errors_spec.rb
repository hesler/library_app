require "rails_helper"

# Exercises the exceptions app (config.exceptions_app), which only runs when
# exceptions are not rendered as detailed debug pages.
RSpec.describe "Error responses", type: :request do
  let(:json) { response.parsed_body }

  it "returns 400 bad_request for a malformed JSON body" do
    post "/books", params: "{bad", headers: { "CONTENT_TYPE" => "application/json" }

    expect(response).to have_http_status(:bad_request)
    expect(response.media_type).to eq("application/json")
    expect(json).to match("error" => { "code" => "bad_request", "message" => String })
    expect(response.body).not_to match(/backtrace|\.rb:\d+/)
  end

  it "returns 404 not_found for an unknown route" do
    get "/nope"

    expect(response).to have_http_status(:not_found)
    expect(response.media_type).to eq("application/json")
    expect(json).to match("error" => { "code" => "not_found", "message" => String })
    expect(response.body).not_to match(/backtrace|\.rb:\d+/)
  end
end
