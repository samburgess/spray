class CreateWalls < ActiveRecord::Migration[8.1]
  def change
    create_table :walls do |t|
      t.string :name, null: false
      t.integer :status, null: false, default: 0
      t.integer :parse_revision_count, null: false, default: 0
      t.datetime :approved_at
      t.text :last_error

      t.timestamps
    end

    add_index :walls, :status
  end
end
