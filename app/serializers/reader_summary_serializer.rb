# Reader without the email, shown on a book's current borrowing.
class ReaderSummarySerializer
  def initialize(reader)
    @reader = reader
  end

  def as_json(*)
    {
      id: @reader.id,
      card_number: @reader.card_number,
      first_name: @reader.first_name,
      last_name: @reader.last_name,
      full_name: @reader.full_name
    }.as_json
  end
end
