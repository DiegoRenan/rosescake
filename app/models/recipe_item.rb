class RecipeItem < ApplicationRecord
  COMPONENT_TYPES = %w[Ingredient Recipe].freeze

  belongs_to :recipe
  belongs_to :component, polymorphic: true

  include FractionalQuantity
  fractional_quantity :quantity

  validates :quantity, numericality: { greater_than: 0 }
  # Besides the standard units, a line can be written in a household measure
  # ("2 colheres de sopa"); MeasureConversion says what that is in g or ml.
  validates :unit, presence: true, inclusion: { in: MeasurementUnit::CODES + KitchenMeasure::CODES }
  # A polymorphic reference has no foreign key, so this inclusion is the only
  # thing keeping an arbitrary class out of the composition tree.
  validates :component_type, inclusion: { in: COMPONENT_TYPES }
  validates :component_id, uniqueness: { scope: [ :recipe_id, :component_type ],
                                         message: "já faz parte desta receita" }
  validate :unit_must_match_component
  validate :must_not_create_cycle

  scope :ordered, -> { order(:position, :id) }

  def component_name
    component&.name
  end

  # The value the component select sends ("Ingredient-3"), to fill it back in.
  def component_key
    "#{component_type}-#{component_id}" if component_type.present? && component_id.present?
  end

  # True when the household measure has no conversion for this ingredient and
  # nothing else is wrong: answering "how much is 1 spoon of it?" is enough to
  # save the line.
  def needs_conversion?
    errors.of_kind?(:unit, :missing_conversion) && errors.size == 1
  end

  # The ingredient exception that would make this line convertible, in the
  # finest unit of the ingredient's own dimension (a spoon of flour in g).
  def missing_conversion
    suggested = MeasurementUnit.compatible?(component.base_unit, "ml") ? "ml" : "g"
    MeasureConversion.new(measure: unit, ingredient: component, unit: suggested)
  end

  # The unit the component is measured in on its own: an ingredient's base unit,
  # or a recipe's yield unit.
  def self.native_unit_for(component)
    case component
    when Ingredient then component.base_unit
    when Recipe then component.yield_unit
    end
  end

  private

  def unit_must_match_component
    return if component.blank? || unit.blank?
    return kitchen_measure_must_convert if KitchenMeasure.exists?(unit)
    return unless MeasurementUnit.exists?(unit)

    native_unit = self.class.native_unit_for(component)
    return if native_unit.blank? || MeasurementUnit.compatible?(unit, native_unit)

    errors.add(:unit, "não é compatível com a unidade de #{component_name} (#{MeasurementUnit.name_for(native_unit)})")
  end

  def kitchen_measure_must_convert
    measure = KitchenMeasure.fetch(unit).label.downcase

    unless component.is_a?(Ingredient)
      errors.add(:unit, "#{measure} só vale para ingredientes; use a unidade de rendimento de #{component_name}")
      return
    end

    return if MeasureConversion::Table.load.convertible?(unit, component)

    errors.add(:unit, :missing_conversion,
               message: "#{measure} não tem conversão para #{component.unit_label}: cadastre em Configurações " \
                        "quanto pesa 1 #{measure} de #{component_name}")
  end

  def must_not_create_cycle
    return unless component.is_a?(Recipe)

    return if recipe_id.blank? || component_id.blank?

    if component_id == recipe_id
      errors.add(:component_id, "não pode ser a própria receita")
    elsif component.descendant_recipe_ids.include?(recipe_id)
      errors.add(:component_id, "criaria uma receita circular")
    end
  end
end
