class CreateResourceTypes < ActiveRecord::Migration[8.1]
  def change
    create_table :resource_types do |t|
      t.string :type, null: false
      t.jsonb :schema_definition, default: {}

      t.timestamps
    end
  end
end
