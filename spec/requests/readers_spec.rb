require "rails_helper"

RSpec.describe "Readers", type: :request do
  let(:uuid_format) { /\A\h{8}-\h{4}-\h{4}-\h{4}-\h{12}\z/ }
  let(:json) { response.parsed_body }

  def post_reader(params)
    post "/readers", params: params, as: :json
  end

  describe "POST /readers" do
    let(:valid_params) { { first_name: "Anna", last_name: "Nowak", email: "anna@example.com" } }

    it "registers a reader" do
      expect { post_reader(valid_params) }.to change(Reader, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(json["card_number"]).to match(/\A\d{6}\z/)
      expect(json).to include("first_name" => "Anna",
                              "last_name" => "Nowak", "full_name" => "Anna Nowak", "email" => "anna@example.com")
      expect(json["id"]).to match(uuid_format)
    end

    it "normalizes the email" do
      post_reader(valid_params.merge(email: "  Anna@Example.COM "))

      expect(response).to have_http_status(:created)
      expect(json["email"]).to eq("anna@example.com")
    end

    it "normalizes the names" do
      post_reader(valid_params.merge(first_name: "  Anna ", last_name: " Nowak   Kowalska "))

      expect(response).to have_http_status(:created)
      expect(json).to include("first_name" => "Anna", "last_name" => "Nowak Kowalska",
                              "full_name" => "Anna Nowak Kowalska")
    end

    it "returns 422 naming first_name and last_name when only a full name is sent" do
      post_reader(full_name: "Anna Nowak", email: "anna@example.com")

      expect(response).to have_http_status(:unprocessable_content)
      expect(json["error"]["code"]).to eq("validation_failed")
      expect(json["error"]["details"].keys).to contain_exactly("first_name", "last_name")
    end

    it "returns 422 for a blank last name" do
      post_reader(valid_params.merge(last_name: " "))

      expect(response).to have_http_status(:unprocessable_content)
      expect(json["error"]["details"].keys).to contain_exactly("last_name")
    end

    it "ignores a client-supplied id" do
      supplied = SecureRandom.uuid
      post_reader(valid_params.merge(id: supplied))

      expect(response).to have_http_status(:created)
      expect(json["id"]).to match(uuid_format)
      expect(json["id"]).not_to eq(supplied)
    end

    it "assigns card numbers in order starting at 100001" do
      numbers = Array.new(3) do |n|
        post_reader(valid_params.merge(email: "reader#{n}@example.com"))
        response.parsed_body["card_number"]
      end

      expect(numbers).to eq(%w[100001 100002 100003])
    end

    it "ignores a client-supplied card number" do
      post_reader(valid_params.merge(card_number: "123456"))

      expect(response).to have_http_status(:created)
      expect(json["card_number"]).to eq("100001")
    end

    it "returns 503 numbers_exhausted and creates nothing when all card numbers are used" do
      NumberSequence.create!(name: "readers.card_number", last_value: 999_999)

      expect { post_reader(valid_params) }.not_to change(Reader, :count)

      expect(response).to have_http_status(:service_unavailable)
      expect(json["error"]["code"]).to eq("numbers_exhausted")
      expect(NumberSequence.find_by!(name: "readers.card_number").last_value).to eq(999_999)
    end

    it "returns 422 when the email is taken in a different case" do
      create(:reader, email: "anna@example.com")
      post_reader(valid_params.merge(email: "ANNA@example.com"))

      expect(response).to have_http_status(:unprocessable_content)
      expect(json["error"]["code"]).to eq("validation_failed")
      expect(json["error"]["details"]).to have_key("email")
    end

    it "returns 422 for the email index when a concurrent insert wins the race" do
      create(:reader, email: "anna@example.com")
      allow(Reader).to receive(:create!) { |attrs| Reader.new(attrs).save!(validate: false) }
      post_reader(valid_params)

      expect(response).to have_http_status(:unprocessable_content)
      expect(json["error"]["code"]).to eq("validation_failed")
      expect(json["error"]["details"].keys).to eq([ "email" ])
    end

    it "does not report a card number collision as an email problem" do
      create(:reader, card_number: "100001")
      NumberSequence.create!(name: "readers.card_number", last_value: 100_000)

      post_reader(valid_params)

      expect(response).to have_http_status(:internal_server_error)
      expect(json["error"]["details"]).to be_nil
    end

    it "returns 422 for an invalid email" do
      post_reader(valid_params.merge(email: "not-an-email"))

      expect(response).to have_http_status(:unprocessable_content)
      expect(json["error"]["code"]).to eq("validation_failed")
      expect(json["error"]["details"]).to have_key("email")
    end

    it "returns 422 naming each invalid field when first name is missing and email blank" do
      post_reader(last_name: "Nowak", email: "")

      expect(response).to have_http_status(:unprocessable_content)
      expect(json["error"]["code"]).to eq("validation_failed")
      expect(json["error"]["details"].keys).to contain_exactly("first_name", "email")
    end

    it "returns 400 for an empty body" do
      post "/readers", headers: { "CONTENT_TYPE" => "application/json" }

      expect(response).to have_http_status(:bad_request)
      expect(json["error"]["code"]).to eq("bad_request")
    end
  end

  describe "GET /readers" do
    it "lists readers ordered by card number" do
      create(:reader, card_number: "100200")
      create(:reader, card_number: "100100")
      get "/readers"

      expect(response).to have_http_status(:ok)
      expect(json.pluck("card_number")).to eq(%w[100100 100200])
      expect(json.first).to include("first_name" => "Anna", "last_name" => "Nowak", "full_name" => "Anna Nowak")
    end

    it "returns an empty array when there are no readers" do
      get "/readers"

      expect(response).to have_http_status(:ok)
      expect(json).to eq([])
    end
  end

  describe "GET /readers/:id" do
    it "returns the reader" do
      reader = create(:reader)
      get "/readers/#{reader.id}"

      expect(response).to have_http_status(:ok)
      expect(json).to eq("id" => reader.id, "card_number" => reader.card_number,
                         "first_name" => reader.first_name, "last_name" => reader.last_name,
                         "full_name" => reader.full_name, "email" => reader.email)
    end

    it "returns 404 for an unknown id" do
      get "/readers/#{SecureRandom.uuid}"

      expect(response).to have_http_status(:not_found)
      expect(json["error"]["code"]).to eq("not_found")
    end

    it "returns 404 for a malformed id" do
      get "/readers/not-a-uuid"

      expect(response).to have_http_status(:not_found)
      expect(json["error"]["code"]).to eq("not_found")
    end
  end
end
