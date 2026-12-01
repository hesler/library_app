require "rails_helper"

RSpec.describe "Borrowings", type: :request do
  let(:json) { response.parsed_body }
  let(:book) { create(:book) }
  let!(:reader) { create(:reader, card_number: "100001") }

  def borrow(book_id, params = { card_number: "100001" })
    post "/books/#{book_id}/borrow", params: params, as: :json
  end

  describe "POST /books/:id/borrow" do
    it "lends an available book for 30 days" do
      travel_to Time.utc(2026, 1, 10, 12) do
        borrow(book.id)
      end

      expect(response).to have_http_status(:created)
      expect(json).to include("due_on" => "2026-02-09", "returned_at" => nil)
      expect(json["id"]).to be_present
      expect(json["borrowed_at"]).to be_present
      expect(json["reader"]).to include("id" => reader.id, "card_number" => "100001",
                                        "first_name" => reader.first_name, "last_name" => reader.last_name,
                                        "full_name" => reader.full_name, "email" => reader.email)

      get "/books/#{book.id}"
      expect(response.parsed_body["status"]).to eq("borrowed")
    end

    it "returns 409 when the book is already borrowed and keeps the borrowing" do
      borrowing = create(:borrowing, book: book)

      expect { borrow(book.id) }.not_to change(Borrowing, :count)

      expect(response).to have_http_status(:conflict)
      expect(json["error"]["code"]).to eq("book_already_borrowed")
      expect(borrowing.reload.returned_at).to be_nil
    end

    it "returns 404 reader_not_found for an unknown card number and keeps the book available" do
      borrow(book.id, { card_number: "999999" })

      expect(response).to have_http_status(:not_found)
      expect(json["error"]["code"]).to eq("reader_not_found")
      expect(book.reload.status).to eq("available")
    end

    it "returns 404 not_found for an unknown book" do
      borrow(SecureRandom.uuid)

      expect(response).to have_http_status(:not_found)
      expect(json["error"]["code"]).to eq("not_found")
    end

    it "returns 404 not_found for a malformed book id" do
      borrow("not-a-uuid")

      expect(response).to have_http_status(:not_found)
      expect(json["error"]["code"]).to eq("not_found")
    end

    it "returns 400 when the card number is missing" do
      borrow(book.id, {})

      expect(response).to have_http_status(:bad_request)
      expect(json["error"]["code"]).to eq("bad_request")
    end

    it "lets a returned book be borrowed again and keeps both in the history" do
      create(:borrowing, :returned, book: book, reader: reader)
      other = create(:reader, card_number: "100002")

      borrow(book.id, { card_number: other.card_number })
      expect(response).to have_http_status(:created)

      get "/books/#{book.id}"
      expect(response.parsed_body["borrowings"].size).to eq(2)
    end
  end

  describe "POST /books/:id/return" do
    it "returns a borrowed book and makes it available" do
      create(:borrowing, book: book, reader: reader)
      post "/books/#{book.id}/return"

      expect(response).to have_http_status(:ok)
      expect(json["returned_at"]).to be_present
      expect(json["reader"]["card_number"]).to eq("100001")

      get "/books/#{book.id}"
      expect(response.parsed_body["status"]).to eq("available")
    end

    it "returns 409 when the book is not borrowed" do
      post "/books/#{book.id}/return"

      expect(response).to have_http_status(:conflict)
      expect(json["error"]["code"]).to eq("book_not_borrowed")
    end

    it "returns 409 when returning twice" do
      create(:borrowing, book: book, reader: reader)
      post "/books/#{book.id}/return"
      post "/books/#{book.id}/return"

      expect(response).to have_http_status(:conflict)
      expect(json["error"]["code"]).to eq("book_not_borrowed")
    end

    it "returns 404 for an unknown book" do
      post "/books/#{SecureRandom.uuid}/return"

      expect(response).to have_http_status(:not_found)
      expect(json["error"]["code"]).to eq("not_found")
    end

    it "returns 404 for a malformed book id" do
      post "/books/not-a-uuid/return"

      expect(response).to have_http_status(:not_found)
      expect(json["error"]["code"]).to eq("not_found")
    end
  end
end
