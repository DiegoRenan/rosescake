# The household measure table on the settings page. SiteSettingsController
# shows it; MeasureConversionsController renders the same page back when a row
# does not save, with that row as it was typed.
module MeasureConversionSettings
  extend ActiveSupport::Concern

  private

  def set_measure_conversions(edited: nil, new_conversion: nil)
    MeasureConversion.ensure_defaults!
    positions = KitchenMeasure::CODES.each_with_index.to_h
    by_position = ->(row) { positions.fetch(row.measure, positions.size) }

    rows = MeasureConversion.includes(:ingredient).map { |row| row == edited ? edited : row }
    @default_conversions = rows.select(&:default?).sort_by(&by_position)
    @exception_conversions = rows.reject(&:default?).sort_by { |row| [ row.ingredient.name, by_position.(row) ] }
    @new_measure_conversion = new_conversion || MeasureConversion.new(measure: "colher_sopa", unit: "g")
  end
end
