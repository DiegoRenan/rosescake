class AddCostingToOrders < ActiveRecord::Migration[8.1]
  def change
    # people_count stays nullable: the public checkout does not collect it, and
    # NULL means "the admin has not said yet". The money columns stay nullable
    # too so nil is never confused with a calculated R$ 0,00 —
    # cost_calculated_at is the single "never calculated" signal.
    add_column :orders, :people_count, :integer
    add_column :orders, :pricing_mode, :string, null: false, default: "margin"
    add_column :orders, :pricing_value, :decimal, precision: 8, scale: 4, null: false, default: 40.0
    add_column :orders, :ingredient_cost, :decimal, precision: 10, scale: 2
    add_column :orders, :indirect_cost_total, :decimal, precision: 10, scale: 2
    add_column :orders, :total_cost, :decimal, precision: 10, scale: 2
    add_column :orders, :suggested_price, :decimal, precision: 10, scale: 2
    add_column :orders, :cost_breakdown, :jsonb, null: false, default: {}
    add_column :orders, :cost_calculated_at, :datetime

    add_check_constraint :orders, "people_count IS NULL OR people_count > 0",
                         name: "orders_people_count_positive"
  end
end
