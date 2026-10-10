class AddNameAndPhoneToUsers < ActiveRecord::Migration[8.1]
  def change
    # Asked at sign-up and used to prefill checkout. Accounts created before
    # this have neither, so both stay nullable.
    add_column :users, :name, :string
    add_column :users, :phone, :string
  end
end
