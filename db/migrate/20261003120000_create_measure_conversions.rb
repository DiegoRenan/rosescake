class CreateMeasureConversions < ActiveRecord::Migration[8.1]
  # Copied here instead of read from KitchenMeasure so the migration keeps
  # inserting the same rows even if the registry changes later.
  DEFAULTS = {
    "colher_cafe" => [ "2.5", "ml" ],
    "colher_cha" => [ "5", "ml" ],
    "colher_sobremesa" => [ "10", "ml" ],
    "colher_sopa" => [ "15", "ml" ],
    "xicara" => [ "240", "ml" ],
    "copo_americano" => [ "190", "ml" ],
    "pitada" => [ "0.5", "g" ]
  }.freeze

  def change
    create_table :measure_conversions do |t|
      t.string :measure, null: false
      t.references :ingredient, foreign_key: true
      t.decimal :quantity, precision: 12, scale: 4, null: false
      t.string :unit, null: false
      t.timestamps
    end

    add_index :measure_conversions, %i[measure ingredient_id], unique: true
    # NULLs are distinct in a unique index, so the default row (no ingredient)
    # needs one of its own to stay one per measure.
    add_index :measure_conversions, :measure, unique: true, where: "ingredient_id IS NULL",
              name: "index_measure_conversions_on_default_measure"
    add_check_constraint :measure_conversions, "quantity > 0", name: "measure_conversions_quantity_positive"

    reversible do |dir|
      dir.up do
        DEFAULTS.each do |measure, (quantity, unit)|
          execute <<~SQL
            INSERT INTO measure_conversions (measure, quantity, unit, created_at, updated_at)
            VALUES (#{connection.quote(measure)}, #{quantity}, #{connection.quote(unit)}, NOW(), NOW())
          SQL
        end
      end
    end
  end
end
