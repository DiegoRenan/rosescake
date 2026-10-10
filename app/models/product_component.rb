class ProductComponent < ApplicationRecord
  COMPONENT_TYPES = %w[Recipe Ingredient].freeze
  # "fixed" is per unit of the product sold — one bag of charcoal per buffet,
  # two buffets means two bags. "per_person" multiplies by the headcount too.
  BASES = %w[fixed per_person].freeze

  belongs_to :product
  belongs_to :component, polymorphic: true

  include FractionalQuantity
  fractional_quantity :quantity

  validates :quantity, numericality: { greater_than: 0 }
  validates :unit, presence: true, inclusion: { in: MeasurementUnit::CODES }
  validates :component_type, inclusion: { in: COMPONENT_TYPES }
  validates :basis, inclusion: { in: BASES }
  validates :component_id, uniqueness: { scope: [ :product_id, :component_type ],
                                         message: "já faz parte deste produto" }
  validate :unit_must_match_component
  validate :component_must_be_usable, on: :create

  scope :ordered, -> { order(:position, :id) }
  scope :per_person, -> { where(basis: "per_person") }

  def component_name
    component&.name
  end

  # The value the component select sends ("Recipe-12"), to fill it back in.
  def component_key
    "#{component_type}-#{component_id}" if component_type.present? && component_id.present?
  end

  def per_person?
    basis == "per_person"
  end

  private

  # On create only: a recipe that goes incomplete LATER stays in the composition
  # of the products already using it. Those products are moved to "review" by the
  # confirmation flow instead. Validating on every save would make them
  # impossible to edit.
  def component_must_be_usable
    return unless component.is_a?(Recipe)
    return if component.usable?

    errors.add(:component_id, "está incompleta e não pode ser adicionada a um produto")
  end

  def unit_must_match_component
    return if component.blank? || unit.blank?
    return unless MeasurementUnit.exists?(unit)

    native_unit = RecipeItem.native_unit_for(component)
    return if native_unit.blank? || MeasurementUnit.compatible?(unit, native_unit)

    errors.add(:unit, "não é compatível com a unidade de #{component_name} (#{MeasurementUnit.name_for(native_unit)})")
  end
end
