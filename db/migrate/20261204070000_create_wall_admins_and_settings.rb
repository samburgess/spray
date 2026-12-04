class CreateWallAdminsAndSettings < ActiveRecord::Migration[8.1]
  def change
    create_table :wall_admins do |t|
      t.string :wall_id, null: false
      t.references :user, null: false, foreign_key: true
      t.timestamps
    end
    add_index :wall_admins, [ :wall_id, :user_id ], unique: true

    create_table :wall_settings do |t|
      t.string :wall_id, null: false
      t.string :name, null: false, limit: 80
      t.timestamps
    end
    add_index :wall_settings, :wall_id, unique: true
  end
end
