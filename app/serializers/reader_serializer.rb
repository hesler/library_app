# Full reader, including the email. See ReaderSummarySerializer for the variant without it.
class ReaderSerializer
  def initialize(reader)
    @reader = reader
  end

  def as_json(*)
    {
      id: @reader.id,
      card_number: @reader.card_number,
      first_name: @reader.first_name,
      last_name: @reader.last_name,
      email: @reader.email,
      full_name: @reader.full_name
    }.as_json
  end
end
