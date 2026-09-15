class Product < ApplicationRecord
  # Costing maturity, orthogonal to `active`: `active` decides whether the shop
  # shows the product, this only tells the admin whether its costing is trusted.
  # A product lands in "review" automatically when a recipe it is made of is
  # marked incomplete.
  enum :status, { complete: "complete", incomplete: "incomplete", review: "review" },
       default: "complete", validate: true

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

  def status_label
    I18n.t("costs.product.status.#{status}", default: status.humanize)
  end

  def formatted_price
    ActionController::Base.helpers.number_to_currency(price, unit: "R$", separator: ",", delimiter: ".")
  end

  def display_unit
    "por #{min_quantity} #{unit}"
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
end
