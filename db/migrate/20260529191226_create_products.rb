class CreateProducts < ActiveRecord::Migration[8.1]
  def change
    create_table :products do |t|
      t.references :category, null: false, foreign_key: true
      t.string :name, null: false
      t.text :description
      t.decimal :price, precision: 10, scale: 2, null: false
      t.integer :min_quantity, null: false, default: 1
      t.string :unit, null: false, default: "unidade"
      t.boolean :active, null: false, default: true
      t.integer :position, null: false, default: 0

      t.timestamps
    end

    add_index :products, [ :category_id, :active ]
    add_index :products, :active
    add_index :products, :position
  end
end
