class CreateRecipes < ActiveRecord::Migration[8.1]
  def change
    create_table :recipes do |t|
      t.string :name, null: false
      t.string :category
      t.decimal :yield_quantity, precision: 12, scale: 4, null: false, default: 1
      t.string :yield_unit, null: false, default: "porcao"
      t.integer :prep_time_minutes
      t.text :instructions
      t.text :notes
      t.boolean :active, null: false, default: true
      t.timestamps
    end

    add_index :recipes, :name, unique: true
    add_index :recipes, :active

    # Divisor when scaling a recipe to the number of batches an order needs.
    add_check_constraint :recipes, "yield_quantity > 0", name: "recipes_yield_quantity_positive"
  end
end
