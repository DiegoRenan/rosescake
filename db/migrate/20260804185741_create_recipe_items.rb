class CreateRecipeItems < ActiveRecord::Migration[8.1]
  def change
    create_table :recipe_items do |t|
      t.references :recipe, null: false, foreign_key: true, index: false
      # Ingredient or Recipe. A polymorphic reference cannot carry a foreign key,
      # so RecipeItem validates the type and both parents use
      # `dependent: :restrict_with_error` to keep these rows from being orphaned.
      t.references :component, polymorphic: true, null: false, index: false
      t.decimal :quantity, precision: 12, scale: 4, null: false
      t.string :unit, null: false
      t.boolean :measured_cooked, null: false, default: false
      t.integer :position, null: false, default: 0
      t.timestamps
    end

    add_index :recipe_items, [ :recipe_id, :position ]
    add_index :recipe_items, [ :component_type, :component_id ]
    # One line per component: two rows for the same ingredient in one recipe is
    # far more often a data-entry slip that silently doubles the cost than a
    # deliberate split.
    add_index :recipe_items, [ :recipe_id, :component_type, :component_id ],
              unique: true, name: "index_recipe_items_on_recipe_and_component"

    add_check_constraint :recipe_items, "quantity > 0", name: "recipe_items_quantity_positive"
  end
end
