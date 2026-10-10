class MeasureConversion < ApplicationRecord
  # How much one household measure (KitchenMeasure) is in grams or millilitres.
  # A row without ingredient is the default for that measure; a row with one is
  # the exception for that ingredient — a spoon of sugar is 12 g, a spoon of
  # flour 7.5 g, and only the default volume (15 ml) is the same for both.
  belongs_to :ingredient, optional: true

  include FractionalQuantity
  fractional_quantity :quantity

  validates :measure, inclusion: { in: KitchenMeasure::CODES }
  validates :unit, inclusion: { in: KitchenMeasure::TARGET_UNITS }
  validates :quantity, numericality: { greater_than: 0 }
  validates :measure, uniqueness: { scope: :ingredient_id, message: "já tem conversão cadastrada" }
  validate :unit_must_match_ingredient
  validate :recipe_items_stay_convertible, on: :update

  before_destroy :keep_default
  before_destroy :keep_recipe_items_convertible

  scope :defaults, -> { where(ingredient_id: nil) }
  scope :exceptions, -> { where.not(ingredient_id: nil) }

  # Default rows come from the migration; this restores any that went missing
  # (a fresh test schema, a replanted database) so the settings table always
  # lists every measure.
  def self.ensure_defaults!
    existing = defaults.pluck(:measure)
    KitchenMeasure::ALL.reject { |measure| measure.code.in?(existing) }.each do |measure|
      create!(measure: measure.code, quantity: measure.default_quantity, unit: measure.default_unit)
    end
  end

  def default?
    ingredient_id.nil?
  end

  def measure_label
    KitchenMeasure.exists?(measure) ? KitchenMeasure.fetch(measure).label : measure
  end

  # The recipe items this row answers for: every item in this measure of its
  # ingredient, or — for a default — of any ingredient without an exception.
  def recipe_items_using
    items = RecipeItem.where(unit: measure, component_type: "Ingredient").includes(:component)
    return items.where(component_id: ingredient_id) unless default?

    excepted = self.class.exceptions.where(measure: measure).select(:ingredient_id)
    items.where.not(component_id: excepted)
  end

  private

  def unit_must_match_ingredient
    return if default? || ingredient.nil? || !MeasurementUnit.exists?(unit)
    return if MeasurementUnit.compatible?(unit, ingredient.base_unit)

    errors.add(:unit, "não é compatível com a unidade de #{ingredient.name} (#{ingredient.unit_label})")
  end

  def recipe_items_stay_convertible
    return unless will_save_change_to_unit? && MeasurementUnit.exists?(unit)

    broken = recipe_items_using.reject { |item| MeasurementUnit.compatible?(unit, item.component.base_unit) }
    add_broken_items_error(broken, "não pode mudar para #{unit}")
  end

  def keep_default
    return unless default?

    errors.add(:base, "A conversão padrão de #{measure_label} não pode ser removida, só alterada")
    throw :abort
  end

  # Without the exception the items fall back to the default, which may not
  # even be in the same dimension (a spoon of flour in ml).
  def keep_recipe_items_convertible
    fallback = Table.load.default_for(measure)
    broken = recipe_items_using.reject { |item| MeasurementUnit.compatible?(fallback.last, item.component.base_unit) }
    return if broken.empty?

    add_broken_items_error(broken, "não pode ser removida")
    throw :abort
  end

  def add_broken_items_error(items, action)
    return if items.empty?

    recipes = Recipe.where(id: items.map(&:recipe_id)).order(:name).pluck(:name)
    errors.add(:base, "A conversão de #{measure_label} #{action}: deixaria sem conversão os itens " \
                      "em #{measure_label} das receitas #{recipes.to_sentence}")
  end
end
