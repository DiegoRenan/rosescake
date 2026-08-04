class CreateProductComponents < ActiveRecord::Migration[8.1]
  def change
    create_table :product_components do |t|
      t.references :product, null: false, foreign_key: true, index: false
      # Recipe or Ingredient, same polymorphic arrangement as recipe_items.
      t.references :component, polymorphic: true, null: false, index: false
      t.decimal :quantity, precision: 12, scale: 4, null: false
      t.string :unit, null: false
      # "fixed" scales with the number of products sold, "per_person" also
      # multiplies by the order's headcount.
      t.string :basis, null: false, default: "fixed"
      t.boolean :measured_cooked, null: false, default: false
      t.integer :position, null: false, default: 0
      t.timestamps
    end

    add_index :product_components, [ :product_id, :position ]
    add_index :product_components, [ :component_type, :component_id ]
    add_index :product_components, [ :product_id, :component_type, :component_id ],
              unique: true, name: "index_product_components_on_product_and_component"

    add_check_constraint :product_components, "quantity > 0", name: "product_components_quantity_positive"
  end
end
