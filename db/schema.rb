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

ActiveRecord::Schema[8.1].define(version: 2026_02_28_090906) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pgcrypto"

  create_table "bookings", force: :cascade do |t|
    t.datetime "approved_at"
    t.string "approved_by"
    t.datetime "created_at", null: false
    t.datetime "end_time", null: false
    t.text "purpose"
    t.bigint "resource_id", null: false
    t.datetime "start_time", null: false
    t.string "status", default: "Pending"
    t.datetime "updated_at", null: false
    t.uuid "user_id", null: false
    t.index ["resource_id"], name: "index_bookings_on_resource_id"
    t.index ["user_id"], name: "index_bookings_on_user_id"
  end

  create_table "histories", force: :cascade do |t|
    t.datetime "checked_in_at"
    t.datetime "created_at", null: false
    t.jsonb "details", default: {}
    t.datetime "end_time"
    t.bigint "original_booking_id"
    t.text "purpose"
    t.text "rejection_reason"
    t.bigint "resource_id"
    t.string "resource_name"
    t.datetime "start_time"
    t.string "status"
    t.datetime "updated_at", null: false
    t.string "user_id"
    t.string "user_name"
  end

  create_table "jwt_denylists", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "exp"
    t.string "jti"
    t.datetime "updated_at", null: false
    t.index ["jti"], name: "index_jwt_denylists_on_jti"
  end

  create_table "resource_types", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.jsonb "schema_definition", default: {}
    t.string "type", null: false
    t.datetime "updated_at", null: false
  end

  create_table "resources", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "description"
    t.boolean "is_active", default: true
    t.string "location", null: false
    t.string "name", null: false
    t.jsonb "properties", default: {}
    t.boolean "requires_approval", default: false
    t.bigint "resource_type_id", null: false
    t.datetime "updated_at", null: false
    t.index ["resource_type_id"], name: "index_resources_on_resource_type_id"
  end

  create_table "users", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email", default: "", null: false
    t.string "employee_id", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "name", null: false
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.string "role", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["employee_id"], name: "index_users_on_employee_id", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  add_foreign_key "bookings", "resources"
  add_foreign_key "bookings", "users"
  add_foreign_key "resources", "resource_types"
end
