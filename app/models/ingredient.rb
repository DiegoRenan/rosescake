class Ingredient < ApplicationRecord
  # Pills, "Sem categoria" e busca sem acento do índice admin, como nas receitas.
  include SearchableByCategory

  belongs_to :category, class_name: "IngredientCategory", optional: true, inverse_of: :ingredients
  delegate :name, to: :category, prefix: true, allow_nil: true

  has_many :purchases, dependent: :destroy
  # The polymorphic component references carry no foreign key, so restricting
  # here is what keeps a recipe from silently losing an ingredient — and its
  # cost — when that ingredient is deleted.
  has_many :recipe_items, as: :component, dependent: :restrict_with_error
  has_many :product_components, as: :component, dependent: :restrict_with_error
  # How much a spoon or cup of THIS ingredient weighs, when it differs from the
  # default volume of the measure.
  has_many :measure_conversions, dependent: :destroy

  validates :name, presence: true, uniqueness: { case_sensitive: false }
  validates :base_unit, presence: true, inclusion: { in: MeasurementUnit::CODES }
  validates :waste_percentage, numericality: { greater_than_or_equal_to: 0, less_than: 100 }
  validates :cooking_factor, numericality: { greater_than: 0 }

  validate :base_unit_stays_compatible

  scope :active, -> { where(active: true) }
  # Sem categoria por último, como o `ORDER BY category` da coluna texto fazia.
  scope :ordered, -> {
    with_category.order(category_attribute.asc.nulls_last, arel_table[:name].asc)
  }

  # Ransack 4 exige a allowlist explícita. `notes` fica de fora, como nas receitas.
  def self.ransackable_attributes(auth_object = nil)
    %w[name active] + _ransackers.keys
  end

  # O nome da categoria mora em ingredient_categories; o SearchableByCategory
  # filtra, busca e lista por ele através do join.
  def self.category_attribute
    IngredientCategory.arel_table[:name]
  end

  def self.with_category
    left_joins(:category)
  end

  def latest_purchase
    purchases.recent.first
  end

  def purchased?
    purchases.exists?
  end

  def unit_cost(price_book = Costing::PriceBook.new)
    price_book.unit_cost(self)
  end

  # Gross-up factor for the waste percentage: 10% of waste means buying 1/0.9 of
  # what the recipe actually uses.
  def waste_multiplier
    BigDecimal(1) / (1 - BigDecimal(waste_percentage.to_s) / 100)
  end

  def unit_label
    MeasurementUnit.exists?(base_unit) ? MeasurementUnit.fetch(base_unit).label : base_unit
  end

  private

  # Switching kg -> unidade on an ingredient that already has purchases (or, from
  # step 3 on, recipe lines) would leave those rows unconvertible and every cost
  # touching them undefined.
  def base_unit_stays_compatible
    return unless persisted? && base_unit_changed?
    return unless MeasurementUnit.exists?(base_unit)

    incompatible = dependent_units.uniq.reject { |unit| MeasurementUnit.compatible?(unit, base_unit) }
    return if incompatible.empty?

    errors.add(:base_unit,
               "não pode mudar para #{unit_label}: existem registros em #{incompatible.to_sentence}")
  end

  # Recipe lines written in a household measure count in the unit the measure
  # resolves to for this ingredient (a spoon of sugar is grams, of milk ml).
  def dependent_units
    conversions = MeasureConversion::Table.load
    recipe_units = recipe_items.pluck(:unit).map do |unit|
      KitchenMeasure.exists?(unit) ? conversions.resolved_unit(unit, self) : unit
    end

    purchases.pluck(:unit) + recipe_units + product_components.pluck(:unit)
  end
end
