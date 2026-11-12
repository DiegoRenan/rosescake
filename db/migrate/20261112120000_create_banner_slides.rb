class CreateBannerSlides < ActiveRecord::Migration[8.1]
  def change
    create_table :banner_slides do |t|
      t.string :title, null: false
      t.string :subtitle
      t.string :cta_label
      t.string :cta_path
      t.string :alt_text
      t.integer :position, null: false, default: 0
      t.boolean :active, null: false, default: true

      t.timestamps
    end
    add_index :banner_slides, [ :active, :position ]
  end
end
