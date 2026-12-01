# Counters for the numbers the library hands out (book serial numbers, reader card numbers).
#
# A PostgreSQL sequence would be the usual tool, but db/schema.rb cannot store it (see
# openspec/changes/generated-numbers/design.md), so the counter is an ordinary table.
class NumberSequence < ApplicationRecord
  class Exhausted < StandardError; end

  # Returns the next number of the counter `name` as a six-digit string. One atomic statement:
  # the first call creates the row at `first`, later calls increment it. The row stays locked
  # until the surrounding transaction ends, so a rollback gives the number back.
  def self.next(name, first:, last: 999_999)
    # Own savepoint: raising Exhausted undoes the increment even without an outer transaction.
    transaction(requires_new: true) do
      value = connection.select_value(sanitize_sql_array([ <<~SQL.squish, name, first ]))
        INSERT INTO number_sequences (id, name, last_value) VALUES (gen_random_uuid(), ?, ?)
        ON CONFLICT (name) DO UPDATE SET last_value = number_sequences.last_value + 1
        RETURNING last_value
      SQL
      raise Exhausted, "#{name} has no numbers left (last is #{last})" if value > last

      format("%06d", value)
    end
  end
end
