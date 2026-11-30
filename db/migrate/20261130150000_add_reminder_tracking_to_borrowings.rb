class AddReminderTrackingToBorrowings < ActiveRecord::Migration[8.1]
  def change
    add_column :borrowings, :before_due_reminder_sent_at, :datetime
    add_column :borrowings, :due_reminder_sent_at, :datetime
    add_index :borrowings, :due_on, where: "returned_at IS NULL", name: "index_borrowings_open_on_due_on"
  end
end
