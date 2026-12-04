class CreateCircuitsAndAddFeetMode < ActiveRecord::Migration[8.1]
  def change
    add_column :boulders, :feet_mode, :string, null: false, default: "set"

    create_table :circuits do |t|
      t.string :wall_id, null: false
      t.string :name, null: false
      t.string :grade, null: false
      t.string :submitter, null: false
      t.string :feet_mode, null: false, default: "set"
      t.json :start_hold_ids, null: false, default: []
      t.json :finish_hold_ids, null: false, default: []
      t.json :feet_only_hold_ids, null: false, default: []
      t.references :user, foreign_key: true
      t.timestamps
    end

    add_index :circuits, [ :wall_id, :created_at ]
  end
end
