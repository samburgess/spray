class CreateAnalysisRuns < ActiveRecord::Migration[8.1]
  def change
    create_table :analysis_runs do |t|
      t.references :wall, null: false, foreign_key: true
      t.integer :run_type, null: false, default: 0
      t.integer :status, null: false, default: 0
      t.text :instruction
      t.string :provider
      t.string :provider_model
      t.jsonb :result, null: false, default: {}
      t.text :error
      t.datetime :completed_at

      t.timestamps
    end


    add_index :analysis_runs, [ :wall_id, :created_at ]
  end
end
