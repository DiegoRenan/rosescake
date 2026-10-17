# "Meus endereços": o cliente guarda vários endereços, um deles o padrão, que
# preenche o checkout. Substitui o endereço único que ficava na conta
# (users.address_*), copiado para cá como padrão.
class CreateAddresses < ActiveRecord::Migration[8.1]
  FIELDS = %i[zip street number complement neighborhood city state].freeze

  def up
    create_table :addresses do |t|
      t.references :user, null: false, foreign_key: true
      FIELDS.each { |field| t.string field, null: field == :complement }
      t.text :instructions
      t.boolean :default, null: false, default: false
      t.timestamps
    end
    # At most one default per customer.
    add_index :addresses, :user_id, unique: true, where: '"default"', name: "index_addresses_on_user_id_default"

    columns = FIELDS + [ :instructions ]
    execute <<~SQL
      INSERT INTO addresses (user_id, #{columns.join(", ")}, "default", created_at, updated_at)
      SELECT id, #{columns.map { |c| "address_#{c}" }.join(", ")}, TRUE, NOW(), NOW()
      FROM users WHERE address_street IS NOT NULL AND address_street <> ''
    SQL

    change_table :users, bulk: true do |t|
      columns.each { |field| t.remove :"address_#{field}" }
    end
  end

  def down
    change_table :users, bulk: true do |t|
      FIELDS.each { |field| t.string :"address_#{field}" }
      t.text :address_instructions
    end

    columns = FIELDS + [ :instructions ]
    execute <<~SQL
      UPDATE users SET #{columns.map { |c| "address_#{c} = a.#{c}" }.join(", ")}
      FROM addresses a WHERE a.user_id = users.id AND a."default"
    SQL

    drop_table :addresses
  end
end
