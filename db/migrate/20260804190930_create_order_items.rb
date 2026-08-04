class CreateOrderItems < ActiveRecord::Migration[8.1]
  def change
    create_table :order_items do |t|
      t.references :order, null: false, foreign_key: true, index: false
      # Nullify rather than cascade: categories already destroy their products,
      # and an old order has to stay readable after its product is gone. The
      # name/price/unit below are the snapshot that makes that possible.
      t.references :product, null: true, foreign_key: { on_delete: :nullify }
      t.string :product_name, null: false
      t.string :unit, null: false, default: "unidade"
      t.decimal :unit_price, precision: 10, scale: 2, null: false, default: 0
      t.integer :quantity, null: false, default: 1
      t.integer :position, null: false, default: 0
      t.timestamps
    end

    add_index :order_items, [ :order_id, :position ]

    add_check_constraint :order_items, "quantity > 0", name: "order_items_quantity_positive"
  end
end
