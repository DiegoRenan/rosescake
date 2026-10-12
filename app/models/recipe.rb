class Recipe < ApplicationRecord
  # How far along the costing is, which is not the same question as `active`
  # (whether the recipe is offered at all).
  include CostingStatus
  # Pills, "Sem categoria" e busca sem acento do índice admin.
  include SearchableByCategory
  include FractionalQuantity
  fractional_quantity :yield_quantity

  # An incomplete recipe cannot ENTER a new composition: its cost is known to be
  # understated. "review" still can — it is valid, it just wants a second look.
  USABLE_STATUSES = %w[complete review].freeze

  # Foto ilustrativa mostrada no card do índice. Mesmas regras do banner em
  # SiteSetting, para que os dois uploads do admin recusem as mesmas coisas.
  ALLOWED_IMAGE_TYPES = %w[image/png image/jpeg image/webp].freeze
  MAX_IMAGE_SIZE = 10.megabytes

  has_one_attached :image

  belongs_to :category, class_name: "RecipeCategory", optional: true, inverse_of: :recipes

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
  validate :acceptable_image
  validate :yield_unit_stays_compatible

  scope :active, -> { where(active: true) }
  # `complete`/`incomplete`/`review` come from the enum; this is the one grouping
  # it cannot generate.
  scope :usable, -> { where(status: USABLE_STATUSES) }

  # Ransack 4 exige a allowlist explícita. `notes` e `instructions` ficam de
  # fora de propósito: são parágrafos inteiros da apostila e casariam com quase
  # qualquer termo digitado.
  def self.ransackable_attributes(auth_object = nil)
    %w[name status active] + _ransackers.keys
  end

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

  # The mirror of `descendant_recipe_ids`: every recipe that reaches this one by
  # using it as a component, at any depth. Same `Set#add?` short-circuit, for the
  # same reason — it has to terminate against data that is already cyclic.
  def ancestor_recipe_ids
    seen = Set.new
    queue = [ id ]

    until queue.empty?
      parents = RecipeItem.where(component_type: "Recipe", component_id: queue.shift).pluck(:recipe_id)
      parents.each { |parent_id| queue << parent_id if seen.add?(parent_id) }
    end

    seen
  end

  # Products whose costing depends on this recipe, directly or through a chain of
  # sub-recipes. `parent_products` is the direct-only case and stays as it is.
  def affected_product_ids
    ProductComponent
      .where(component_type: "Recipe", component_id: [ id ] + ancestor_recipe_ids.to_a)
      .distinct
      .pluck(:product_id)
  end

  def ingredient_lines(price_book = Costing::PriceBook.new)
    Costing::Explosion.for_recipe(self, price_book: price_book)
  end

  def total_cost(price_book = Costing::PriceBook.new)
    ingredient_lines(price_book).sum(BigDecimal(0), &:cost)
  end

  # `total` permite ao índice explodir a receita uma vez só e derivar o custo
  # unitário dela, em vez de explodir a mesma receita duas vezes por card.
  def cost_per_yield(price_book = Costing::PriceBook.new, total: nil)
    total ||= total_cost(price_book)
    (total / BigDecimal(yield_quantity.to_s)).round(Costing::MONEY_SCALE, Costing::ROUNDING)
  end

  # About how many kg (or litres) the recipe makes, from its ingredients. `lines`
  # lets a caller that already exploded the recipe for its cost reuse them.
  def yield_estimate(price_book = Costing::PriceBook.new, lines: nil)
    Costing::YieldEstimate.new(lines || ingredient_lines(price_book))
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

  private

  # Switching ml -> unidade on a recipe that another recipe or a product already
  # uses "in ml" would leave those lines unconvertible and every cost touching
  # them — the admin index included — raising instead of rendering.
  def yield_unit_stays_compatible
    return unless persisted? && yield_unit_changed?
    return unless MeasurementUnit.exists?(yield_unit)

    users = (recipe_items.includes(:recipe).map { |item| [ item.recipe.name, item.unit ] } +
             product_components.includes(:product).map { |component| [ component.product.name, component.unit ] })
    blocked = users.reject { |_name, unit| MeasurementUnit.compatible?(unit, yield_unit) }.map(&:first).uniq
    return if blocked.empty?

    errors.add(:yield_unit,
               "não pode mudar para #{yield_label}: #{blocked.to_sentence} usa esta receita em outra unidade. " \
               "Ajuste a quantidade lá primeiro")
  end

  def acceptable_image
    return unless image.attached?

    unless image.blob.content_type.in?(ALLOWED_IMAGE_TYPES)
      errors.add(:image, "deve ser uma imagem PNG, JPG ou WEBP")
    end

    if image.blob.byte_size > MAX_IMAGE_SIZE
      errors.add(:image, "deve ter no máximo 10 MB")
    end
  end
end
