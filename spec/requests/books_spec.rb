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
      allow(Book).to receive(:create!).and_raise(ActiveRecord::RecordNotUnique)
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

    it "shows the borrower of a borrowed book and null for an available one" do
      borrowed = create(:book, serial_number: "000100")
      create(:book, serial_number: "000200")
      reader = create(:reader)
      create(:borrowing, book: borrowed, reader: reader, borrowed_at: Time.utc(2026, 1, 10))
      get "/books"

      expect(json[0]["status"]).to eq("borrowed")
      expect(json[0]["current_borrowing"]).to eq(
        "borrowed_at" => "2026-01-10T00:00:00.000Z", "due_on" => "2026-02-09",
        "reader" => { "id" => reader.id, "card_number" => reader.card_number, "first_name" => reader.first_name,
                      "last_name" => reader.last_name, "full_name" => reader.full_name }
      )
      expect(json[1]).to include("status" => "available", "current_borrowing" => nil)
    end

    it "issues the same number of queries for one and for several borrowed books" do
      count_queries = lambda do
        count = 0
        counter = ->(*, payload) { count += 1 unless payload[:name] == "SCHEMA" }
        ActiveSupport::Notifications.subscribed(counter, "sql.active_record") { get "/books" }
        count
      end

      create(:borrowing)
      one = count_queries.call
      create_list(:borrowing, 3)
      several = count_queries.call

      expect(several).to eq(one)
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
                         "title" => book.title, "author" => book.author, "status" => "available",
                         "current_borrowing" => nil, "borrowings" => [])
    end

    it "includes the borrowing history, newest first, with reader emails" do
      book = create(:book)
      anna = create(:reader)
      jan = create(:reader)
      create(:borrowing, :returned, book: book, reader: anna, borrowed_at: 5.days.ago)
      create(:borrowing, book: book, reader: jan, borrowed_at: 1.day.ago)
      get "/books/#{book.id}"

      expect(json["status"]).to eq("borrowed")
      expect(json["current_borrowing"]["reader"]["id"]).to eq(jan.id)
      expect(json["borrowings"].map { |b| b["reader"]["id"] }).to eq([ jan.id, anna.id ])
      expect(json["borrowings"].map { |b| b["returned_at"].nil? }).to eq([ true, false ])
      expect(json["borrowings"][0]["reader"]).to include("email" => jan.email, "first_name" => jan.first_name,
                                                              "last_name" => jan.last_name, "full_name" => jan.full_name)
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

    it "deletes a returned book together with its history" do
      book = create(:book)
      create(:borrowing, :returned, book: book)

      expect { delete "/books/#{book.id}" }.to change(Borrowing, :count).by(-1)
      expect(response).to have_http_status(:no_content)
    end

    it "returns 409 for a borrowed book and keeps it" do
      book = create(:book)
      create(:borrowing, book: book)

      expect { delete "/books/#{book.id}" }.not_to change { [ Book.count, Borrowing.count ] }
      expect(response).to have_http_status(:conflict)
      expect(json["error"]["code"]).to eq("book_borrowed")
    end

    it "returns 404 for an unknown id" do
      delete "/books/#{SecureRandom.uuid}"

      expect(response).to have_http_status(:not_found)
      expect(json["error"]["code"]).to eq("not_found")
    end
  end
end
