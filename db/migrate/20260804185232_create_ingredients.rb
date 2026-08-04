class CreateIngredients < ActiveRecord::Migration[8.1]
  def change
    create_table :ingredients do |t|
      t.string :name, null: false
      t.string :category
      t.string :base_unit, null: false, default: "kg"
      t.decimal :waste_percentage, precision: 5, scale: 2, null: false, default: 0
      t.decimal :cooking_factor, precision: 6, scale: 3, null: false, default: 1.0
      t.text :notes
      t.boolean :active, null: false, default: true
      t.timestamps
    end

    add_index :ingredients, :name, unique: true
    add_index :ingredients, :active

    # Both columns are divisors in the costing engine: a 100% waste or a zero
    # cooking factor would blow up every calculation touching the ingredient.
    add_check_constraint :ingredients,
                         "waste_percentage >= 0 AND waste_percentage < 100",
                         name: "ingredients_waste_percentage_range"
    add_check_constraint :ingredients, "cooking_factor > 0", name: "ingredients_cooking_factor_positive"
  end
end
