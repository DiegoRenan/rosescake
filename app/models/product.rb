class Product < ApplicationRecord
  # Costing maturity, orthogonal to `active`. A product lands in "review"
  # automatically when a recipe it is made of is marked incomplete.
  include CostingStatus

  belongs_to :category
  has_one_attached :image
  # What this product is made of, for costing. A product with no components
  # simply has no known cost yet.
  has_many :components, -> { ordered }, class_name: "ProductComponent",
                                        dependent: :destroy, inverse_of: :product

  validates :name, presence: true
  validates :price, presence: true,
                    numericality: { greater_than_or_equal_to: 0 }
  validates :min_quantity, numericality: { only_integer: true, greater_than: 0 }
  validates :unit, presence: true
  validates :category, presence: true

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:position, :name) }
  scope :for_category, ->(category) { where(category: category) }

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
    label = "por #{unit}"
    min_quantity.to_i > 1 ? "#{label} · mínimo #{min_quantity}" : label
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
end
