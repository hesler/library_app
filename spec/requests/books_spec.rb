require "rails_helper"

RSpec.describe "Books", type: :request do
  let(:uuid_format) { /\A\h{8}-\h{4}-\h{4}-\h{4}-\h{12}\z/ }
  let(:json) { response.parsed_body }

  def post_book(params, as: :json)
    post "/books", params: params, as: as
  end

  describe "POST /books" do
    let(:valid_params) { { serial_number: "000123", title: "Dune", author: "Frank Herbert" } }

    it "creates a book and reports it as available" do
      expect { post_book(valid_params) }.to change(Book, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(json).to include("serial_number" => "000123", "title" => "Dune",
                              "author" => "Frank Herbert", "status" => "available")
      expect(json["id"]).to match(uuid_format)
    end

    it "accepts a nested book payload" do
      post_book({ book: valid_params })

      expect(response).to have_http_status(:created)
    end

    it "ignores a client-supplied id" do
      supplied = SecureRandom.uuid
      post_book(valid_params.merge(id: supplied))

      expect(response).to have_http_status(:created)
      expect(json["id"]).to match(uuid_format)
      expect(json["id"]).not_to eq(supplied)
    end

    it "returns 422 when the serial number is taken" do
      create(:book, serial_number: "000123")
      post_book(valid_params)

      expect(response).to have_http_status(:unprocessable_content)
      expect(json["error"]["code"]).to eq("validation_failed")
      expect(json["error"]["details"]).to have_key("serial_number")
    end

    it "returns 422 when a concurrent insert wins the unique index race" do
      create(:book, serial_number: "000123")
      allow_any_instance_of(Book).to receive(:valid?).and_return(true)
      post_book(valid_params)

      expect(response).to have_http_status(:unprocessable_content)
      expect(json["error"]["details"]).to have_key("serial_number")
    end

    %w[12345 12a456].each do |serial|
      it "returns 422 for serial number #{serial}" do
        post_book(valid_params.merge(serial_number: serial))

        expect(response).to have_http_status(:unprocessable_content)
        expect(json["error"]["code"]).to eq("validation_failed")
        expect(json["error"]["details"]).to have_key("serial_number")
      end
    end

    it "returns 422 naming each invalid field when title is missing and author blank" do
      post_book({ serial_number: "000123", author: "" })

      expect(response).to have_http_status(:unprocessable_content)
      expect(json["error"]["code"]).to eq("validation_failed")
      expect(json["error"]["message"]).to be_present
      expect(json["error"]["details"].keys).to contain_exactly("title", "author")
      expect(json["error"]["details"]["title"]).to all(be_a(String))
    end

    it "returns 400 for an empty body" do
      post "/books", headers: { "CONTENT_TYPE" => "application/json" }

      expect(response).to have_http_status(:bad_request)
      expect(json["error"]["code"]).to eq("bad_request")
    end
  end

  describe "GET /books" do
    it "lists books ordered by serial number with status" do
      create(:book, serial_number: "000200")
      create(:book, serial_number: "000100")
      get "/books"

      expect(response).to have_http_status(:ok)
      expect(json.pluck("serial_number")).to eq(%w[000100 000200])
      expect(json.pluck("status")).to all(eq("available"))
    end

    it "returns an empty array when there are no books" do
      get "/books"

      expect(response).to have_http_status(:ok)
      expect(json).to eq([])
    end
  end

  describe "GET /books/:id" do
    it "returns the book" do
      book = create(:book)
      get "/books/#{book.id}"

      expect(response).to have_http_status(:ok)
      expect(json).to eq("id" => book.id, "serial_number" => book.serial_number,
                         "title" => book.title, "author" => book.author, "status" => "available")
    end

    it "returns 404 for an unknown id" do
      get "/books/#{SecureRandom.uuid}"

      expect(response).to have_http_status(:not_found)
      expect(json["error"]["code"]).to eq("not_found")
      expect(json["error"]["message"]).to be_present
    end

    it "returns 404 for a malformed id" do
      get "/books/not-a-uuid"

      expect(response).to have_http_status(:not_found)
      expect(json["error"]["code"]).to eq("not_found")
    end
  end

  describe "DELETE /books/:id" do
    it "deletes the book" do
      book = create(:book)
      delete "/books/#{book.id}"

      expect(response).to have_http_status(:no_content)
      expect(response.body).to be_empty

      get "/books/#{book.id}"
      expect(response).to have_http_status(:not_found)
    end

    it "returns 404 for an unknown id" do
      delete "/books/#{SecureRandom.uuid}"

      expect(response).to have_http_status(:not_found)
      expect(json["error"]["code"]).to eq("not_found")
    end
  end
end
