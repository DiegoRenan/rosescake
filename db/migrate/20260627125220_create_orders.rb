class CreateOrders < ActiveRecord::Migration[8.1]
  def change
    create_table :orders do |t|
      t.references :user, null: false, foreign_key: true
      t.string   :status, null: false, default: "pending"
      t.date     :event_date
      t.text     :message
      t.text     :cart_summary
      t.decimal  :total, precision: 10, scale: 2

      t.timestamps
    end

    add_index :orders, :status
    add_index :orders, :created_at
  end
end
