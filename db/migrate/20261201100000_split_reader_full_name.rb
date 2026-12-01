# Replaces readers.full_name with first_name and last_name.
#
# The split is lossy by nature. Up: first_name is the text before the first
# space and last_name is everything after it (both trimmed, inner whitespace
# collapsed), so "Anna Maria Nowak" becomes "Anna" / "Maria Nowak". A name
# without a space is used for BOTH fields ("Madonna" / "Madonna"). Down joins
# the parts back as "first last", so a split name is restored, a single-word
# name comes back doubled.
#
# Whitespace is normalized like Ruby's String#squish: non-breaking spaces,
# tabs and other [[:space:]] characters become one plain space. The migration
# raises if a row would end up with a blank name (an empty or whitespace-only
# full_name), so it fails loudly and the transaction leaves the old schema.
#
# Deploy note: it takes ACCESS EXCLUSIVE on readers for the whole transaction,
# and the old code breaks as soon as full_name is gone, so deploy it stop-the-world
# (stop the old app instances, migrate, start the new ones).
class SplitReaderFullName < ActiveRecord::Migration[8.1]
  def up
    add_column :readers, :first_name, :string
    add_column :readers, :last_name, :string

    execute <<~SQL.squish
      UPDATE readers
      SET first_name = split_part(squished.name, ' ', 1),
          last_name = COALESCE(NULLIF(substr(squished.name, strpos(squished.name, ' ') + 1), ''), squished.name)
      FROM (
        SELECT id, btrim(regexp_replace(translate(full_name, chr(160), ' '), '[[:space:]]+', ' ', 'g')) AS name
        FROM readers
      ) AS squished
      WHERE readers.id = squished.id
    SQL

    blank = select_value("SELECT count(*) FROM readers WHERE btrim(first_name) = '' OR btrim(last_name) = ''").to_i
    raise "#{blank} reader(s) have a blank full_name; fix them before migrating" if blank.positive?

    change_column_null :readers, :first_name, false
    change_column_null :readers, :last_name, false
    remove_column :readers, :full_name
  end

  def down
    add_column :readers, :full_name, :string
    execute "UPDATE readers SET full_name = first_name || ' ' || last_name"
    change_column_null :readers, :full_name, false
    remove_column :readers, :last_name
    remove_column :readers, :first_name
  end
end
