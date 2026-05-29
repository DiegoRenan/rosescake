class CreateInquiries < ActiveRecord::Migration[8.1]
  def change
    create_table :inquiries do |t|
      t.string :name, null: false
      t.string :email, null: false
      t.string :phone
      t.text :message
      t.text :cart_summary
      t.date :event_date
      t.string :status, null: false, default: "pending"

      t.timestamps
    end

    add_index :inquiries, :status
    add_index :inquiries, :created_at
  end
end
