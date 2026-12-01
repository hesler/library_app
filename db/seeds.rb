# Demo data for trying the API right after startup. Idempotent: records are
# looked up by their natural key (card_number / serial_number), never deleted.

[
  { card_number: "100001", first_name: "Anna", last_name: "Nowak", email: "anna.nowak@example.com" },
  { card_number: "100002", first_name: "Jan", last_name: "Kowalski", email: "jan.kowalski@example.com" },
  { card_number: "100003", first_name: "Maria", last_name: "Wisniewska", email: "maria.wisniewska@example.com" }
].each do |attrs|
  Reader.find_or_create_by!(card_number: attrs[:card_number]) do |reader|
    reader.first_name = attrs[:first_name]
    reader.last_name = attrs[:last_name]
    reader.email = attrs[:email]
  end
end

[
  { serial_number: "200001", title: "Dune", author: "Frank Herbert" },
  { serial_number: "200002", title: "Solaris", author: "Stanislaw Lem" },
  { serial_number: "200003", title: "Neuromancer", author: "William Gibson" },
  { serial_number: "200004", title: "The Left Hand of Darkness", author: "Ursula K. Le Guin" },
  { serial_number: "200005", title: "Foundation", author: "Isaac Asimov" }
].each do |attrs|
  Book.find_or_create_by!(serial_number: attrs[:serial_number]) do |book|
    book.title = attrs[:title]
    book.author = attrs[:author]
  end
end
