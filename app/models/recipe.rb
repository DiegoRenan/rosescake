class Recipe < ApplicationRecord
  # How far along the costing is, which is not the same question as `active`
  # (whether the recipe is offered at all). Stored as a string so the column
  # reads the same as the other status columns in this schema.
  enum :status, { complete: "complete", incomplete: "incomplete", review: "review" },
       default: "complete", validate: true

  # An incomplete recipe cannot ENTER a new composition: its cost is known to be
  # understated. "review" still can — it is valid, it just wants a second look.
  USABLE_STATUSES = %w[complete review].freeze

  has_many :items, -> { ordered }, class_name: "RecipeItem", dependent: :destroy, inverse_of: :recipe
  # This recipe used as a component of something else.
  has_many :recipe_items, as: :component, dependent: :restrict_with_error
  has_many :parent_recipes, through: :recipe_items, source: :recipe
  has_many :product_components, as: :component, dependent: :restrict_with_error
  has_many :parent_products, through: :product_components, source: :product

  validates :name, presence: true, uniqueness: { case_sensitive: false }
  validates :yield_quantity, numericality: { greater_than: 0 }
  validates :yield_unit, presence: true, inclusion: { in: MeasurementUnit::CODES }
  validates :prep_time_minutes, numericality: { only_integer: true, greater_than_or_equal_to: 0 },
                                allow_nil: true

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:category, :name) }
  # `complete`/`incomplete`/`review` come from the enum; this is the one grouping
  # it cannot generate.
  scope :usable, -> { where(status: USABLE_STATUSES) }

  # Every recipe reachable from this one, at any depth. `Set#add?` short-circuits
  # on a node already seen, so this terminates even against data that is already
  # cyclic — which matters because it is what the cycle validation relies on.
  def descendant_recipe_ids
    seen = Set.new
    queue = [ id ]

    until queue.empty?
      children = RecipeItem.where(recipe_id: queue.shift, component_type: "Recipe").pluck(:component_id)
      children.each { |child_id| queue << child_id if seen.add?(child_id) }
    end

    seen
  end

  def ingredient_lines(price_book = Costing::PriceBook.new)
    Costing::Explosion.for_recipe(self, price_book: price_book)
  end

  def total_cost(price_book = Costing::PriceBook.new)
    ingredient_lines(price_book).sum(BigDecimal(0), &:cost)
  end

  def cost_per_yield(price_book = Costing::PriceBook.new)
    (total_cost(price_book) / BigDecimal(yield_quantity.to_s)).round(Costing::MONEY_SCALE, Costing::ROUNDING)
  end

  def yield_label
    MeasurementUnit.exists?(yield_unit) ? MeasurementUnit.fetch(yield_unit).label : yield_unit
  end

  def used_in
    parent_recipes.to_a
  end

  # Whether this recipe may be added to a product's composition.
  def usable?
    status.in?(USABLE_STATUSES)
  end

  def status_label
    I18n.t("costs.recipe.status.#{status}", default: status.humanize)
  end
end
