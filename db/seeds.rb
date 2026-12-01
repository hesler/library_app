# Demo data for trying the API right after startup. Idempotent: records are
# looked up by their natural key (reader email, book title and author), never deleted.
# The system assigns the numbers. Title + author is only a natural key for the demo data
# (there is no unique index; a real catalog has several copies of a title).

[
  { first_name: "Anna", last_name: "Nowak", email: "anna.nowak@example.com" },
  { first_name: "Jan", last_name: "Kowalski", email: "jan.kowalski@example.com" },
  { first_name: "Maria", last_name: "Wisniewska", email: "maria.wisniewska@example.com" }
].each do |attrs|
  Reader.find_or_create_by!(email: attrs[:email]) do |reader|
    reader.first_name = attrs[:first_name]
    reader.last_name = attrs[:last_name]
  end
end

[
  { title: "Dune", author: "Frank Herbert" },
  { title: "Solaris", author: "Stanislaw Lem" },
  { title: "Neuromancer", author: "William Gibson" },
  { title: "The Left Hand of Darkness", author: "Ursula K. Le Guin" },
  { title: "Foundation", author: "Isaac Asimov" }
].each do |attrs|
  Book.find_or_create_by!(title: attrs[:title], author: attrs[:author])
end
