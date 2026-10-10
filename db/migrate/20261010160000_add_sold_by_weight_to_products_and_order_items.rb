class AddSoldByWeightToProductsAndOrderItems < ActiveRecord::Migration[8.1]
  def change
    # "unit" keeps today's behaviour; "weight" sells by the kg, the customer
    # picking a weight between min and max in steps of `weight_step` (all kg).
    add_column :products, :sold_by, :string, null: false, default: "unit"
    add_column :products, :weight_min, :decimal, precision: 6, scale: 3
    add_column :products, :weight_max, :decimal, precision: 6, scale: 3
    add_column :products, :weight_step, :decimal, precision: 6, scale: 3

    # The kg chosen for a line sold by weight; nil for a line sold by the unit.
    add_column :order_items, :weight, :decimal, precision: 6, scale: 3
    add_check_constraint :order_items, "weight IS NULL OR weight > 0", name: "order_items_weight_positive"
  end
end
