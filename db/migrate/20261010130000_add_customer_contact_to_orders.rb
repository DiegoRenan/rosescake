class AddCustomerContactToOrders < ActiveRecord::Migration[8.1]
  def change
    # The user only has an e-mail; the shop needs a name to address the
    # customer and, when given, a phone to settle delivery. Older orders have
    # neither, so both stay nullable.
    add_column :orders, :customer_name, :string
    add_column :orders, :customer_phone, :string
  end
end
