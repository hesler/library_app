# Counters for system-assigned serial and card numbers (see NumberSequence).
#
# Up: creates number_sequences, adds the six-digit check constraint to books.serial_number
# (readers already have one) and starts both counters above every existing number, so
# the next assigned number is always free: GREATEST(first - 1, largest existing number).
# An invalid serial number makes the constraint fail, and the transaction leaves the old schema.
class AddNumberSequences < ActiveRecord::Migration[8.1]
  COUNTERS = [
    { name: "books.serial_number", table: "books", column: "serial_number", first: 200_001 },
    { name: "readers.card_number", table: "readers", column: "card_number", first: 100_001 }
  ].freeze

  def up
    create_table :number_sequences, id: :uuid do |t|
      t.string :name, null: false
      t.integer :last_value, null: false
      t.index :name, unique: true
    end

    add_check_constraint :books, "serial_number ~ '^[0-9]{6}$'", name: "books_serial_number_format"

    COUNTERS.each do |counter|
      execute <<~SQL.squish
        INSERT INTO number_sequences (name, last_value)
        SELECT #{connection.quote(counter[:name])},
               GREATEST(#{counter[:first] - 1}, COALESCE(MAX(#{counter[:column]}::integer), 0))
        FROM #{counter[:table]}
      SQL
    end
  end

  def down
    remove_check_constraint :books, name: "books_serial_number_format"
    drop_table :number_sequences
  end
end
