class CreateAudits < ActiveRecord::Migration[8.1]
  def change
    create_table :audits do |t|
      t.bigint :original_booking_id
      t.string :user_id
      t.string :user_name
      t.bigint :resource_id
      t.string :resource_name
      t.datetime :start_time
      t.datetime :end_time
      t.text :purpose
      t.string :status
      t.text :rejection_reason
      t.datetime :checked_in_at
      t.jsonb :details, default: {}

      t.timestamps
    end
  end
end
