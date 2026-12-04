class AddHandFootHoldsToRoutes < ActiveRecord::Migration[8.1]
  def change
    add_column :boulders, :hand_foot_hold_ids, :json, null: false, default: []
    add_column :circuits, :hand_foot_hold_ids, :json, null: false, default: []
  end
end
