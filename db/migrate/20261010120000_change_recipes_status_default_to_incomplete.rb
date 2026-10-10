class ChangeRecipesStatusDefaultToIncomplete < ActiveRecord::Migration[8.1]
  def change
    # A new recipe has no items and no purchases behind them yet, so its cost
    # cannot be trusted until the admin says so. Products keep "complete".
    change_column_default :recipes, :status, from: "complete", to: "incomplete"
  end
end
