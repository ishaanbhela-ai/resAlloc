class CreateResources < ActiveRecord::Migration[8.1]
  def change
    create_table :resources do |t|
      t.string :name, null: false
      t.references :resource_type, null: false, foreign_key: true
      t.string :location, null: false
      t.text :description
      t.boolean :is_active, default: true
      t.boolean :requires_approval, default: false
      t.jsonb :properties, default: {}

      t.timestamps
    end
  end
end
