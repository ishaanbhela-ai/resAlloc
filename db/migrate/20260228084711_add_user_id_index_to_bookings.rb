class AddUserIdIndexToBookings < ActiveRecord::Migration[8.1]
  def change
    add_index :bookings, :user_id
  end
end
