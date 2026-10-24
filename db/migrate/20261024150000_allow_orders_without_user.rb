# Orders an admin enters by hand (a phone or WhatsApp customer) have no account.
class AllowOrdersWithoutUser < ActiveRecord::Migration[8.1]
  def change
    change_column_null :orders, :user_id, true
  end
end
