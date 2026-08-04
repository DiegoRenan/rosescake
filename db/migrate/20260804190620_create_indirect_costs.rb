class CreateIndirectCosts < ActiveRecord::Migration[8.1]
  def change
    create_table :indirect_costs do |t|
      t.string :name, null: false
      # per_order, per_person, percentage_of_cost, percentage_of_price.
      t.string :kind, null: false, default: "per_order"
      t.decimal :value, precision: 10, scale: 2, null: false, default: 0
      t.text :notes
      t.boolean :active, null: false, default: true
      t.integer :position, null: false, default: 0
      t.timestamps
    end

    add_index :indirect_costs, :name, unique: true
    add_index :indirect_costs, [ :active, :position ]

    add_check_constraint :indirect_costs, "value >= 0", name: "indirect_costs_value_non_negative"
  end
end
