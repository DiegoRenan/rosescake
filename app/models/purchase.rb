class Purchase < ApplicationRecord
  belongs_to :ingredient

  include FractionalQuantity
  fractional_quantity :quantity

  validates :quantity, numericality: { greater_than: 0 }
  validates :amount_paid, numericality: { greater_than_or_equal_to: 0 }
  validates :purchased_on, presence: true
  validates :unit, presence: true, inclusion: { in: MeasurementUnit::CODES }
  validate :unit_must_match_ingredient

  # Ties on the same date are broken by id so "the latest purchase" is never
  # ambiguous — two purchases entered on the same day must not swap places
  # between two runs of the same calculation.
  scope :recent, -> { order(purchased_on: :desc, id: :desc) }
  scope :for_ingredient, ->(ingredient) { where(ingredient: ingredient) }

  # What one `ingredient.base_unit` cost on this purchase: R$ 720 for 12 kg is
  # R$ 60,00 per kg.
  def unit_price
    return nil if ingredient.nil? || quantity.blank? || quantity.to_d.zero?
    return nil unless MeasurementUnit.compatible?(unit, ingredient.base_unit)

    base_quantity = MeasurementUnit.convert(quantity, from: unit, to: ingredient.base_unit)
    (BigDecimal(amount_paid.to_s) / base_quantity).round(Costing::RATE_SCALE, Costing::ROUNDING)
  end

  private

  def unit_must_match_ingredient
    return if ingredient.nil? || unit.blank?
    return unless MeasurementUnit.exists?(unit)
    return if MeasurementUnit.compatible?(unit, ingredient.base_unit)

    errors.add(:unit, "não é compatível com a unidade base do ingrediente (#{ingredient.unit_label})")
  end
end
