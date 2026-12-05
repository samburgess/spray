class CreateAscents < ActiveRecord::Migration[8.1]
  def change
    create_table :ascents do |t|
      t.references :user, null: false, foreign_key: true
      t.string :route_type, null: false
      t.bigint :route_id, null: false
      t.text :notes
      t.string :suggested_grade
      t.timestamps
    end

    add_index :ascents, [ :route_type, :route_id, :created_at ]
  end
end
