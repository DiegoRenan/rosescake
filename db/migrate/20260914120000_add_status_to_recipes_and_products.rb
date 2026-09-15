class AddStatusToRecipesAndProducts < ActiveRecord::Migration[8.1]
  def change
    # Costing maturity, deliberately orthogonal to `active` (shop visibility).
    # The "complete" default preserves today's behaviour for every row that
    # already exists: the seeds use find_or_create_by! and never rewrite old
    # rows, so this default is what backfills the existing data.
    add_column :recipes, :status, :string, null: false, default: "complete"
    add_column :products, :status, :string, null: false, default: "complete"

    add_index :recipes, :status
    add_index :products, :status
  end
end
