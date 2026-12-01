require "rails_helper"

RSpec.describe "Readers", type: :request do
  let(:uuid_format) { /\A\h{8}-\h{4}-\h{4}-\h{4}-\h{12}\z/ }
  let(:json) { response.parsed_body }

  def post_reader(params)
    post "/readers", params: params, as: :json
  end

  describe "POST /readers" do
    let(:valid_params) { { card_number: "100001", first_name: "Anna", last_name: "Nowak", email: "anna@example.com" } }

    it "registers a reader" do
      expect { post_reader(valid_params) }.to change(Reader, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(json).to include("card_number" => "100001", "first_name" => "Anna",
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
      post_reader(card_number: "100001", full_name: "Anna Nowak", email: "anna@example.com")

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

    it "returns 422 when the card number is taken" do
      create(:reader, card_number: "100001")
      post_reader(valid_params)

      expect(response).to have_http_status(:unprocessable_content)
      expect(json["error"]["code"]).to eq("validation_failed")
      expect(json["error"]["details"]).to have_key("card_number")
    end

    it "returns 422 when the email is taken in a different case" do
      create(:reader, email: "anna@example.com")
      post_reader(valid_params.merge(email: "ANNA@example.com"))

      expect(response).to have_http_status(:unprocessable_content)
      expect(json["error"]["code"]).to eq("validation_failed")
      expect(json["error"]["details"]).to have_key("email")
    end

    # Each race example makes validations pass, then lets the real unique index reject the insert.
    describe "when a concurrent insert wins the unique index race" do
      before do
        allow(Reader).to receive(:create!) { |attrs| Reader.new(attrs).save!(validate: false) }
      end

      it "returns 422 for the card number index" do
        create(:reader, card_number: "100001")
        post_reader(valid_params)

        expect(response).to have_http_status(:unprocessable_content)
        expect(json["error"]["code"]).to eq("validation_failed")
        expect(json["error"]["details"].keys).to eq([ "card_number" ])
      end

      it "returns 422 for the email index" do
        create(:reader, email: "anna@example.com")
        post_reader(valid_params)

        expect(response).to have_http_status(:unprocessable_content)
        expect(json["error"]["code"]).to eq("validation_failed")
        expect(json["error"]["details"].keys).to eq([ "email" ])
      end

      it "re-raises when the violated index is not mapped to a field" do
        stub_const("ReadersController::UNIQUE_INDEX_FIELDS", {}.freeze)
        create(:reader, email: "anna@example.com")

        post_reader(valid_params)

        expect(response).to have_http_status(:internal_server_error)
        expect(json["error"]["details"]).to be_nil
      end
    end

    %w[12345 12a456].each do |card_number|
      it "returns 422 for card number #{card_number}" do
        post_reader(valid_params.merge(card_number: card_number))

        expect(response).to have_http_status(:unprocessable_content)
        expect(json["error"]["code"]).to eq("validation_failed")
        expect(json["error"]["details"]).to have_key("card_number")
      end
    end

    it "returns 422 for an invalid email" do
      post_reader(valid_params.merge(email: "not-an-email"))

      expect(response).to have_http_status(:unprocessable_content)
      expect(json["error"]["code"]).to eq("validation_failed")
      expect(json["error"]["details"]).to have_key("email")
    end

    it "returns 422 naming each invalid field when first name is missing and email blank" do
      post_reader(card_number: "100001", last_name: "Nowak", email: "")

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
