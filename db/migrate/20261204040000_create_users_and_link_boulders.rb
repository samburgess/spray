class CreateUsersAndLinkBoulders < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :provider, null: false
      t.string :uid, null: false
      t.string :name, null: false
      t.string :email, null: false
      t.timestamps
    end

    add_index :users, [ :provider, :uid ], unique: true
    add_reference :boulders, :user, foreign_key: true
  end
end
