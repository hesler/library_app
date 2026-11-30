class CreateBorrowings < ActiveRecord::Migration[8.1]
  def change
    create_table :borrowings, id: :uuid do |t|
      t.references :book, type: :uuid, null: false, foreign_key: { on_delete: :cascade }
      t.references :reader, type: :uuid, null: false, foreign_key: true
      t.datetime :borrowed_at, null: false
      t.date :due_on, null: false
      t.datetime :returned_at

      t.timestamps
    end
    add_index :borrowings, :book_id, unique: true, where: "returned_at IS NULL",
                                     name: "index_borrowings_one_open_per_book"
  end
end
