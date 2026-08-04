class CreatePurchases < ActiveRecord::Migration[8.1]
  def change
    create_table :purchases do |t|
      t.references :ingredient, null: false, foreign_key: true, index: false
      t.decimal :quantity, precision: 12, scale: 4, null: false
      t.string :unit, null: false
      t.decimal :amount_paid, precision: 10, scale: 2, null: false
      t.string :supplier
      t.date :purchased_on, null: false
      t.timestamps
    end

    # Powers the deterministic "most recent purchase" lookup, which breaks ties
    # on the same date by id.
    add_index :purchases, [ :ingredient_id, :purchased_on, :id ]

    # Divisor for the unit price.
    add_check_constraint :purchases, "quantity > 0", name: "purchases_quantity_positive"
    add_check_constraint :purchases, "amount_paid >= 0", name: "purchases_amount_paid_non_negative"
  end
end
