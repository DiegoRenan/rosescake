class RecipeItem < ApplicationRecord
  COMPONENT_TYPES = %w[Ingredient Recipe].freeze

  belongs_to :recipe
  belongs_to :component, polymorphic: true

  validates :quantity, numericality: { greater_than: 0 }
  validates :unit, presence: true, inclusion: { in: MeasurementUnit::CODES }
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
    return unless MeasurementUnit.exists?(unit)

    native_unit = self.class.native_unit_for(component)
    return if native_unit.blank? || MeasurementUnit.compatible?(unit, native_unit)

    errors.add(:unit, "não é compatível com a unidade de #{component_name} (#{native_unit})")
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
