class CreateHolds < ActiveRecord::Migration[8.1]
  def change
    create_table :holds do |t|
      t.references :wall, null: false, foreign_key: true
      t.string :stable_key, null: false
      t.jsonb :polygon, null: false, default: []
      t.jsonb :bounding_box, null: false, default: []
      t.decimal :confidence, precision: 5, scale: 4, null: false, default: 0
      t.integer :review_state, null: false, default: 0
      t.text :uncertainty_reason
      t.string :color_hint
      t.integer :sort_order, null: false, default: 0

      t.timestamps
    end


    add_index :holds, [ :wall_id, :stable_key ], unique: true
    add_index :holds, [ :wall_id, :review_state ]
  end
end
