class AddCostingSettingsToSiteSettings < ActiveRecord::Migration[8.1]
  def change
    # Which purchase price the cost engine uses, plus the house pricing defaults
    # a new order inherits. The existing singleton row picks up the defaults.
    add_column :site_settings, :costing_method, :string, null: false, default: "last_purchase"
    add_column :site_settings, :costing_average_count, :integer, null: false, default: 3
    add_column :site_settings, :default_pricing_mode, :string, null: false, default: "margin"
    add_column :site_settings, :default_pricing_value, :decimal, precision: 8, scale: 4,
                                                                 null: false, default: 40.0
  end
end
