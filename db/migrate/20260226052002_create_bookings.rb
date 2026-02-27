class CreateBookings < ActiveRecord::Migration[8.1]
  def change
    create_table :bookings do |t|
      t.references :resource, null: false, foreign_key: true
      t.uuid :user_id, null: false
      t.datetime :start_time, null: false
      t.datetime :end_time, null: false
      t.text :purpose
      t.string :status, default: "Pending"
      t.string :approved_by
      t.datetime :approved_at

      t.timestamps
    end

    add_foreign_key :bookings, :users, column: :user_id
  end
end
