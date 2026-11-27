class CreateTags < ActiveRecord::Migration[8.1]
  def change
    # What a product is good for ("Casamento", "Sobremesa"). Unlike the
    # category, a product takes as many as apply.
    create_table :tags do |t|
      t.string :name, null: false

      t.timestamps
    end
    add_index :tags, "lower(name)", unique: true, name: "index_tags_on_lower_name"

    create_table :product_tags do |t|
      # No index of its own: the unique one below starts with product_id.
      t.references :product, null: false, foreign_key: true, index: false
      t.references :tag, null: false, foreign_key: true

      t.timestamps
    end
    add_index :product_tags, [ :product_id, :tag_id ], unique: true
  end
end
