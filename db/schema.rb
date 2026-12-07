# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_06_230000) do
  create_table "ascents", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "route_type", null: false
    t.bigint "route_id", null: false
    t.text "notes"
    t.string "suggested_grade"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["route_type", "route_id", "created_at"], name: "index_ascents_on_route_type_and_route_id_and_created_at"
    t.index ["user_id"], name: "index_ascents_on_user_id"
  end

  create_table "boulders", force: :cascade do |t|
    t.string "wall_id", null: false
    t.string "name", null: false
    t.string "grade", null: false
    t.string "submitter", null: false
    t.json "start_hold_ids", default: [], null: false
    t.json "finish_hold_ids", default: [], null: false
    t.json "feet_only_hold_ids", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id"
    t.string "feet_mode", default: "set", null: false
    t.json "hand_foot_hold_ids", default: [], null: false
    t.index ["user_id"], name: "index_boulders_on_user_id"
    t.index ["wall_id", "created_at"], name: "index_boulders_on_wall_id_and_created_at"
  end

  create_table "circuits", force: :cascade do |t|
    t.string "wall_id", null: false
    t.string "name", null: false
    t.string "grade", null: false
    t.string "submitter", null: false
    t.string "feet_mode", default: "set", null: false
    t.json "start_hold_ids", default: [], null: false
    t.json "finish_hold_ids", default: [], null: false
    t.json "feet_only_hold_ids", default: [], null: false
    t.integer "user_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.json "hand_foot_hold_ids", default: [], null: false
    t.index ["user_id"], name: "index_circuits_on_user_id"
    t.index ["wall_id", "created_at"], name: "index_circuits_on_wall_id_and_created_at"
  end

  create_table "users", force: :cascade do |t|
    t.string "provider", null: false
    t.string "uid", null: false
    t.string "name", null: false
    t.string "email", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider", "uid"], name: "index_users_on_provider_and_uid", unique: true
  end

  create_table "wall_admins", force: :cascade do |t|
    t.string "wall_id", null: false
    t.integer "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_wall_admins_on_user_id"
    t.index ["wall_id", "user_id"], name: "index_wall_admins_on_wall_id_and_user_id", unique: true
  end

  create_table "wall_hold_edits", force: :cascade do |t|
    t.string "wall_id", null: false
    t.string "hold_id", null: false
    t.json "polygon", null: false
    t.boolean "deleted", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["wall_id", "hold_id"], name: "index_wall_hold_edits_on_wall_id_and_hold_id", unique: true
  end

  create_table "wall_settings", force: :cascade do |t|
    t.string "wall_id", null: false
    t.string "name", limit: 80, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["wall_id"], name: "index_wall_settings_on_wall_id", unique: true
  end

  add_foreign_key "ascents", "users"
  add_foreign_key "boulders", "users"
  add_foreign_key "circuits", "users"
  add_foreign_key "wall_admins", "users"
end
