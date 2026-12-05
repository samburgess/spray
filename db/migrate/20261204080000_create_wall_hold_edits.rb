class CreateWallHoldEdits < ActiveRecord::Migration[8.1]
  def change
    create_table :wall_hold_edits do |t|
      t.string :wall_id, null: false
      t.string :hold_id, null: false
      t.json :polygon, null: false
      t.timestamps
    end

    add_index :wall_hold_edits, [ :wall_id, :hold_id ], unique: true
  end
end
