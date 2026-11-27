class Product < ApplicationRecord
  # Costing maturity, orthogonal to `active`. A product lands in "review"
  # automatically when a recipe it is made of is marked incomplete.
  include CostingStatus
  include RefreshesAdminDashboard

  belongs_to :category
  # `image` is the main photo: the one on the menu card, the cart and orders.
  # `photos` are the extra ones, seen only in the product page's gallery.
  has_one_attached :image
  has_many_attached :photos
  # What this product is made of, for costing. A product with no components
  # simply has no known cost yet.
  has_many :components, -> { ordered }, class_name: "ProductComponent",
                                        dependent: :destroy, inverse_of: :product
  # What the product is good for, shown in the shop as "Indicado para".
  has_many :product_tags, dependent: :destroy
  has_many :tags, -> { ordered }, through: :product_tags

  validates :name, presence: true
  validates :price, presence: true,
                    numericality: { greater_than_or_equal_to: 0 }
  validates :min_quantity, numericality: { only_integer: true, greater_than: 0 }
  validates :unit, presence: true
  validates :category, presence: true
  validate :acceptable_photos

  ALLOWED_PHOTO_TYPES = %w[image/png image/jpeg image/webp].freeze
  MAX_PHOTO_SIZE = 10.megabytes
  MAX_PHOTOS = 10

  # "unit": priced and ordered by the unit, as always. "weight": `price` is per
  # kg and the customer picks a weight from `weight_options`.
  SOLD_BY = %w[unit weight].freeze
  # Keeps the weight select a list someone can actually scroll.
  MAX_WEIGHT_OPTIONS = 50

  validates :sold_by, inclusion: { in: SOLD_BY }
  with_options if: :by_weight? do
    validates :weight_min, numericality: { greater_than: 0 }
    validates :weight_step, numericality: { greater_than: 0 }
    validates :weight_max, numericality: { greater_than_or_equal_to: :weight_min }, if: -> { weight_min.present? }
  end
  validate :weight_range_fits_steps, if: :by_weight?

  # Archived products are kept for the orders that point at them, but leave
  # the admin list and the shop for good. `active` builds on it, so every shop
  # query (catalogue, cart, repeat order) skips them without knowing.
  scope :unarchived, -> { where(archived_at: nil) }
  scope :archived, -> { where.not(archived_at: nil) }
  scope :active, -> { unarchived.where(active: true) }
  scope :ordered, -> { order(:position, :name) }
  scope :for_category, ->(category) { where(category: category) }
  # A subquery rather than a join: no repeated rows, and it composes with the rest.
  scope :tagged_with, ->(tag) { where(id: ProductTag.where(tag: tag).select(:product_id)) }

  def archived?
    archived_at.present?
  end

  # Also inactive, so an archived product never reads as "on sale" anywhere.
  # Columns only: archiving must work even for a product that no longer passes
  # its own validations.
  def archive!
    update_columns(archived_at: Time.current, active: false, updated_at: Time.current)
    refresh_admin_dashboard
  end

  # Back in the admin list, but still inactive: it only returns to the shop
  # once someone turns it on again.
  def restore!
    update_columns(archived_at: nil, updated_at: Time.current)
    refresh_admin_dashboard
  end

  # Every photo of the product page's gallery, the main one first.
  def gallery
    [ image.attachment, *photos ].compact
  end

  def image_or_placeholder
    image.attached? ? image : nil
  end

  def formatted_price
    ActionController::Base.helpers.number_to_currency(price, unit: "R$", separator: ",", delimiter: ".")
  end

  # The price is per unit and the minimum is only where the counter starts,
  # so "por 25 unidade" read as the price of the pack. `unit` is free text in
  # the singular ("unidade", "bolo"), hence no plural.
  def display_unit
    return "por kg" if by_weight?

    label = "por #{unit}"
    min_quantity.to_i > 1 ? "#{label} · mínimo #{min_quantity}" : label
  end

  def by_weight?
    sold_by == "weight"
  end

  # The weights the customer can pick, in kg: 1.0, 1.5, 2.0... up to the max.
  def weight_options
    return [] unless by_weight? && weight_min.to_d.positive? && weight_step.to_d.positive? && weight_max.present?

    count = ((weight_max - weight_min) / weight_step).floor
    (0..count.clamp(0, MAX_WEIGHT_OPTIONS - 1)).map { |index| weight_min + weight_step * index }
  end

  def weight_option?(weight)
    weight.present? && weight_options.include?(BigDecimal(weight.to_s))
  rescue ArgumentError
    false
  end

  def composed?
    components.any?
  end

  def requires_people_count?
    components.per_person.any?
  end

  def estimated_cost(people_count: nil, price_book: Costing::PriceBook.new)
    Costing::Explosion
      .for_product(self, people_count: people_count, price_book: price_book)
      .sum(BigDecimal(0), &:cost)
  end

  # The ingredient lines each component contributes to ONE product sold — a
  # per-person component for one person. The page shows a weight per row from
  # these and passes them on to the totals below, so nothing explodes twice.
  def component_lines(price_book = Costing::PriceBook.new)
    explosion = Costing::Explosion.new(price_book)

    components.includes(:component).index_with do |component|
      explosion.call(component.component, BigDecimal(component.quantity.to_s), component.unit,
                     measured_cooked: component.measured_cooked, path: [ name ])
    end
  end

  # About how much one product weighs. The per-person components count only
  # with a headcount; without one, `per_person_yield_estimate` gives them apart.
  def yield_estimate(people_count: nil, price_book: Costing::PriceBook.new, lines: nil)
    lines ||= component_lines(price_book)

    Costing::YieldEstimate.new(lines.flat_map do |component, rows|
      next rows unless component.per_person?
      next [] if people_count.blank?

      rows.map { |line| line.with(net_quantity: line.net_quantity * people_count.to_i) }
    end)
  end

  def per_person_yield_estimate(price_book = Costing::PriceBook.new, lines: nil)
    lines ||= component_lines(price_book)
    Costing::YieldEstimate.new(lines.select { |component, _| component.per_person? }.values.flatten)
  end

  # How many kg the composition describes — one cake as it is built in the
  # admin. A product sold by weight is costed per kg from this, and an order of
  # 1.5 kg scales the composition by 1.5 / this. Nil when nothing in the
  # composition has a weight.
  def composition_weight_kg(price_book = Costing::PriceBook.new)
    estimate = yield_estimate(price_book: price_book)
    (estimate.total / 1000) unless estimate.empty?
  end

  private

  def acceptable_photos
    if photos.size > MAX_PHOTOS
      errors.add(:photos, "podem ser no máximo #{MAX_PHOTOS}")
    end
    if photos.any? { |photo| !photo.blob.content_type.in?(ALLOWED_PHOTO_TYPES) }
      errors.add(:photos, "devem ser imagens PNG, JPG ou WEBP")
    end
    if photos.any? { |photo| photo.blob.byte_size > MAX_PHOTO_SIZE }
      errors.add(:photos, "devem ter no máximo 10 MB cada")
    end
  end

  def weight_range_fits_steps
    return unless weight_min.to_d.positive? && weight_step.to_d.positive? && weight_max.to_d >= weight_min.to_d

    steps = (weight_max - weight_min) / weight_step
    if steps != steps.floor
      errors.add(:weight_max, "precisa cair num passo: de #{weight_min.to_s("F")} kg somando #{weight_step.to_s("F")} kg")
    elsif steps + 1 > MAX_WEIGHT_OPTIONS
      errors.add(:weight_step, "deixa opções demais (máximo #{MAX_WEIGHT_OPTIONS}); aumente o passo")
    end
  end
end
