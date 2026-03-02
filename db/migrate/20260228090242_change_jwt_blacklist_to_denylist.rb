class ChangeJwtBlacklistToDenylist < ActiveRecord::Migration[8.1]
  def change
    rename_table :jwt_blacklists, :jwt_denylists
  end
end
