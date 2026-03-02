class ChangeAuditNameToHistory < ActiveRecord::Migration[8.1]
  def change
    rename_table :audits, :histories
  end
end
