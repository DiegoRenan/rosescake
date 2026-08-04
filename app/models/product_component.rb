class ProductComponent < ApplicationRecord
  COMPONENT_TYPES = %w[Recipe Ingredient].freeze
  # "fixed" is per unit of the product sold — one bag of charcoal per buffet,
  # two buffets means two bags. "per_person" multiplies by the headcount too.
  BASES = %w[fixed per_person].freeze

  belongs_to :product
  belongs_to :component, polymorphic: true

  validates :quantity, numericality: { greater_than: 0 }
  validates :unit, presence: true, inclusion: { in: MeasurementUnit::CODES }
  validates :component_type, inclusion: { in: COMPONENT_TYPES }
  validates :basis, inclusion: { in: BASES }
  validates :component_id, uniqueness: { scope: [ :product_id, :component_type ],
                                         message: "já faz parte deste produto" }
  validate :unit_must_match_component

  scope :ordered, -> { order(:position, :id) }
  scope :per_person, -> { where(basis: "per_person") }

  def component_name
    component&.name
  end

  def per_person?
    basis == "per_person"
  end

  private

  def unit_must_match_component
    return if component.blank? || unit.blank?
    return unless MeasurementUnit.exists?(unit)

    native_unit = RecipeItem.native_unit_for(component)
    return if native_unit.blank? || MeasurementUnit.compatible?(unit, native_unit)

    errors.add(:unit, "não é compatível com a unidade de #{component_name} (#{native_unit})")
  end
end
