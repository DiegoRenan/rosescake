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

ActiveRecord::Schema[8.1].define(version: 2026_11_27_171153) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "unaccent"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "addresses", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "zip", null: false
    t.string "street", null: false
    t.string "number", null: false
    t.string "complement"
    t.string "neighborhood", null: false
    t.string "city", null: false
    t.string "state", null: false
    t.text "instructions"
    t.boolean "default", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_addresses_on_user_id"
    t.index ["user_id"], name: "index_addresses_on_user_id_default", unique: true, where: "\"default\""
  end

  create_table "admin_users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.datetime "updated_at", null: false
    t.string "theme"
    t.string "font_size"
    t.index ["email"], name: "index_admin_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_admin_users_on_reset_password_token", unique: true
  end

  create_table "banner_slides", force: :cascade do |t|
    t.string "title", null: false
    t.string "subtitle"
    t.string "cta_label"
    t.string "cta_path"
    t.string "alt_text"
    t.integer "position", default: 0, null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active", "position"], name: "index_banner_slides_on_active_and_position"
  end

  create_table "categories", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "description"
    t.string "name", null: false
    t.integer "position", default: 0, null: false
    t.string "slug", null: false
    t.datetime "updated_at", null: false
    t.index ["position"], name: "index_categories_on_position"
    t.index ["slug"], name: "index_categories_on_slug", unique: true
  end

  create_table "indirect_costs", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.string "kind", default: "per_order", null: false
    t.string "name", null: false
    t.text "notes"
    t.integer "position", default: 0, null: false
    t.datetime "updated_at", null: false
    t.decimal "value", precision: 10, scale: 2, default: "0.0", null: false
    t.index ["active", "position"], name: "index_indirect_costs_on_active_and_position"
    t.index ["name"], name: "index_indirect_costs_on_name", unique: true
    t.check_constraint "value >= 0::numeric", name: "indirect_costs_value_non_negative"
  end

  create_table "ingredient_categories", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((name)::text)", name: "index_ingredient_categories_on_lower_name", unique: true
  end

  create_table "ingredients", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.string "base_unit", default: "kg", null: false
    t.decimal "cooking_factor", precision: 6, scale: 3, default: "1.0", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.text "notes"
    t.datetime "updated_at", null: false
    t.decimal "waste_percentage", precision: 5, scale: 2, default: "0.0", null: false
    t.bigint "category_id"
    t.index ["active"], name: "index_ingredients_on_active"
    t.index ["category_id"], name: "index_ingredients_on_category_id"
    t.index ["name"], name: "index_ingredients_on_name", unique: true
    t.check_constraint "cooking_factor > 0::numeric", name: "ingredients_cooking_factor_positive"
    t.check_constraint "waste_percentage >= 0::numeric AND waste_percentage < 100::numeric", name: "ingredients_waste_percentage_range"
  end

  create_table "inquiries", force: :cascade do |t|
    t.text "cart_summary"
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.date "event_date"
    t.text "message"
    t.string "name", null: false
    t.string "phone"
    t.string "status", default: "pending", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at"], name: "index_inquiries_on_created_at"
    t.index ["status"], name: "index_inquiries_on_status"
  end

  create_table "measure_conversions", force: :cascade do |t|
    t.string "measure", null: false
    t.bigint "ingredient_id"
    t.decimal "quantity", precision: 12, scale: 4, null: false
    t.string "unit", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["ingredient_id"], name: "index_measure_conversions_on_ingredient_id"
    t.index ["measure", "ingredient_id"], name: "index_measure_conversions_on_measure_and_ingredient_id", unique: true
    t.index ["measure"], name: "index_measure_conversions_on_default_measure", unique: true, where: "(ingredient_id IS NULL)"
    t.check_constraint "quantity > 0::numeric", name: "measure_conversions_quantity_positive"
  end

  create_table "order_items", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "order_id", null: false
    t.integer "position", default: 0, null: false
    t.bigint "product_id"
    t.string "product_name", null: false
    t.integer "quantity", default: 1, null: false
    t.string "unit", default: "unidade", null: false
    t.decimal "unit_price", precision: 10, scale: 2, default: "0.0", null: false
    t.datetime "updated_at", null: false
    t.decimal "weight", precision: 6, scale: 3
    t.index ["order_id", "position"], name: "index_order_items_on_order_id_and_position"
    t.index ["product_id"], name: "index_order_items_on_product_id"
    t.check_constraint "quantity > 0", name: "order_items_quantity_positive"
    t.check_constraint "weight IS NULL OR weight > 0::numeric", name: "order_items_weight_positive"
  end

  create_table "orders", force: :cascade do |t|
    t.text "cart_summary"
    t.jsonb "cost_breakdown", default: {}, null: false
    t.datetime "cost_calculated_at"
    t.datetime "created_at", null: false
    t.date "event_date"
    t.decimal "indirect_cost_total", precision: 10, scale: 2
    t.decimal "ingredient_cost", precision: 10, scale: 2
    t.text "message"
    t.integer "people_count"
    t.string "pricing_mode", default: "margin", null: false
    t.decimal "pricing_value", precision: 8, scale: 4, default: "40.0", null: false
    t.string "status", default: "pending", null: false
    t.decimal "suggested_price", precision: 10, scale: 2
    t.decimal "total", precision: 10, scale: 2
    t.decimal "total_cost", precision: 10, scale: 2
    t.datetime "updated_at", null: false
    t.bigint "user_id"
    t.datetime "items_changed_at"
    t.string "customer_name"
    t.string "customer_phone"
    t.string "delivery_zip"
    t.string "delivery_street"
    t.string "delivery_number"
    t.string "delivery_complement"
    t.string "delivery_neighborhood"
    t.string "delivery_city"
    t.string "delivery_state"
    t.text "delivery_instructions"
    t.index ["created_at"], name: "index_orders_on_created_at"
    t.index ["status"], name: "index_orders_on_status"
    t.index ["user_id"], name: "index_orders_on_user_id"
    t.check_constraint "people_count IS NULL OR people_count > 0", name: "orders_people_count_positive"
  end

  create_table "product_components", force: :cascade do |t|
    t.string "basis", default: "fixed", null: false
    t.bigint "component_id", null: false
    t.string "component_type", null: false
    t.datetime "created_at", null: false
    t.boolean "measured_cooked", default: false, null: false
    t.integer "position", default: 0, null: false
    t.bigint "product_id", null: false
    t.decimal "quantity", precision: 12, scale: 4, null: false
    t.string "unit", null: false
    t.datetime "updated_at", null: false
    t.index ["component_type", "component_id"], name: "index_product_components_on_component_type_and_component_id"
    t.index ["product_id", "component_type", "component_id"], name: "index_product_components_on_product_and_component", unique: true
    t.index ["product_id", "position"], name: "index_product_components_on_product_id_and_position"
    t.check_constraint "quantity > 0::numeric", name: "product_components_quantity_positive"
  end

  create_table "product_tags", force: :cascade do |t|
    t.bigint "product_id", null: false
    t.bigint "tag_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id", "tag_id"], name: "index_product_tags_on_product_id_and_tag_id", unique: true
    t.index ["tag_id"], name: "index_product_tags_on_tag_id"
  end

  create_table "products", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.bigint "category_id", null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.integer "min_quantity", default: 1, null: false
    t.string "name", null: false
    t.integer "position", default: 0, null: false
    t.decimal "price", precision: 10, scale: 2, null: false
    t.string "status", default: "complete", null: false
    t.string "unit", default: "unidade", null: false
    t.datetime "updated_at", null: false
    t.string "sold_by", default: "unit", null: false
    t.decimal "weight_min", precision: 6, scale: 3
    t.decimal "weight_max", precision: 6, scale: 3
    t.decimal "weight_step", precision: 6, scale: 3
    t.datetime "archived_at"
    t.index ["active"], name: "index_products_on_active"
    t.index ["archived_at"], name: "index_products_on_archived_at"
    t.index ["category_id", "active"], name: "index_products_on_category_id_and_active"
    t.index ["category_id"], name: "index_products_on_category_id"
    t.index ["position"], name: "index_products_on_position"
    t.index ["status"], name: "index_products_on_status"
  end

  create_table "purchases", force: :cascade do |t|
    t.decimal "amount_paid", precision: 10, scale: 2, null: false
    t.datetime "created_at", null: false
    t.bigint "ingredient_id", null: false
    t.date "purchased_on", null: false
    t.decimal "quantity", precision: 12, scale: 4, null: false
    t.string "supplier"
    t.string "unit", null: false
    t.datetime "updated_at", null: false
    t.index ["ingredient_id", "purchased_on", "id"], name: "index_purchases_on_ingredient_id_and_purchased_on_and_id"
    t.check_constraint "amount_paid >= 0::numeric", name: "purchases_amount_paid_non_negative"
    t.check_constraint "quantity > 0::numeric", name: "purchases_quantity_positive"
  end

  create_table "recipe_categories", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((name)::text)", name: "index_recipe_categories_on_lower_name", unique: true
  end

  create_table "recipe_items", force: :cascade do |t|
    t.bigint "component_id", null: false
    t.string "component_type", null: false
    t.datetime "created_at", null: false
    t.boolean "measured_cooked", default: false, null: false
    t.integer "position", default: 0, null: false
    t.decimal "quantity", precision: 12, scale: 4, null: false
    t.bigint "recipe_id", null: false
    t.string "unit", null: false
    t.datetime "updated_at", null: false
    t.index ["component_type", "component_id"], name: "index_recipe_items_on_component_type_and_component_id"
    t.index ["recipe_id", "component_type", "component_id"], name: "index_recipe_items_on_recipe_and_component", unique: true
    t.index ["recipe_id", "position"], name: "index_recipe_items_on_recipe_id_and_position"
    t.check_constraint "quantity > 0::numeric", name: "recipe_items_quantity_positive"
  end

  create_table "recipes", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.text "instructions"
    t.string "name", null: false
    t.text "notes"
    t.integer "prep_time_minutes"
    t.string "status", default: "incomplete", null: false
    t.datetime "updated_at", null: false
    t.decimal "yield_quantity", precision: 12, scale: 4, default: "1.0", null: false
    t.string "yield_unit", default: "porcao", null: false
    t.bigint "category_id"
    t.index ["active"], name: "index_recipes_on_active"
    t.index ["category_id"], name: "index_recipes_on_category_id"
    t.index ["name"], name: "index_recipes_on_name", unique: true
    t.index ["status"], name: "index_recipes_on_status"
    t.check_constraint "yield_quantity > 0::numeric", name: "recipes_yield_quantity_positive"
  end

  create_table "site_settings", force: :cascade do |t|
    t.integer "costing_average_count", default: 3, null: false
    t.string "costing_method", default: "last_purchase", null: false
    t.datetime "created_at", null: false
    t.string "default_pricing_mode", default: "margin", null: false
    t.decimal "default_pricing_value", precision: 8, scale: 4, default: "40.0", null: false
    t.datetime "updated_at", null: false
    t.string "whatsapp"
    t.string "instagram"
    t.string "facebook_url"
  end

  create_table "tags", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((name)::text)", name: "index_tags_on_lower_name", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.datetime "confirmation_sent_at"
    t.string "confirmation_token"
    t.datetime "confirmed_at"
    t.datetime "created_at", null: false
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.string "unconfirmed_email"
    t.datetime "updated_at", null: false
    t.string "name"
    t.string "phone"
    t.string "theme"
    t.string "font_size"
    t.string "provider"
    t.string "uid"
    t.index ["confirmation_token"], name: "index_users_on_confirmation_token", unique: true
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["provider", "uid"], name: "index_users_on_provider_and_uid", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "addresses", "users"
  add_foreign_key "ingredients", "ingredient_categories", column: "category_id"
  add_foreign_key "measure_conversions", "ingredients"
  add_foreign_key "order_items", "orders"
  add_foreign_key "order_items", "products", on_delete: :nullify
  add_foreign_key "orders", "users"
  add_foreign_key "product_components", "products"
  add_foreign_key "product_tags", "products"
  add_foreign_key "product_tags", "tags"
  add_foreign_key "products", "categories"
  add_foreign_key "purchases", "ingredients"
  add_foreign_key "recipe_items", "recipes"
  add_foreign_key "recipes", "recipe_categories", column: "category_id"
end
