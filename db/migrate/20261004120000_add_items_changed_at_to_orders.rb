class AddItemsChangedAtToOrders < ActiveRecord::Migration[8.1]
  def change
    # Compared with cost_calculated_at to tell a frozen cost from a stale one.
    # updated_at would not do: changing the status also bumps it.
    add_column :orders, :items_changed_at, :datetime
  end
end
