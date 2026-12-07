class AddDeletedToWallHoldEdits < ActiveRecord::Migration[8.1]
  def change
    add_column :wall_hold_edits, :deleted, :boolean, default: false, null: false
  end
end
