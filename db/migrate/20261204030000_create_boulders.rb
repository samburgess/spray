class CreateBoulders < ActiveRecord::Migration[8.1]
  def change
    create_table :boulders do |t|
      t.string :wall_id, null: false
      t.string :name, null: false
      t.string :grade, null: false
      t.string :submitter, null: false
      t.json :start_hold_ids, null: false, default: []
      t.json :finish_hold_ids, null: false, default: []
      t.json :feet_only_hold_ids, null: false, default: []

      t.timestamps
    end

    add_index :boulders, [ :wall_id, :created_at ]
  end
end
