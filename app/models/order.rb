class Order < ApplicationRecord
  STATUSES = %w[pending contacted confirmed cancelled].freeze
  # "margin" is profit as a share of the selling price, "markup" a multiplier on
  # the cost. See Costing::OrderCost for why they are not interchangeable.
  PRICING_MODES = %w[margin markup].freeze

  belongs_to :user
  has_many :items, -> { ordered }, class_name: "OrderItem", dependent: :destroy, inverse_of: :order

  validates :status, inclusion: { in: STATUSES }
  validates :pricing_mode, inclusion: { in: PRICING_MODES }
  validates :pricing_value, numericality: { greater_than: 0 }
  validates :people_count, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
  # Only on create: orders placed before checkout asked for a name have none,
  # and the admin still has to move them through the statuses.
  validates :customer_name, presence: true, on: :create
  # Same reason: orders from before checkout asked where to deliver have none.
  validates :delivery_address, presence: true, on: :create

  scope :recent, -> { order(created_at: :desc) }

  def self.from_cart(cart, user, params)
    settings = SiteSetting.instance
    products = Product.where(id: cart.items.map(&:product_id)).index_by(&:id)

    order = new(
      user:           user,
      customer_name:  params[:customer_name],
      customer_phone: params[:customer_phone].presence,
      delivery_address: params[:delivery_address],
      message:        params[:message],
      event_date:     params[:event_date],
      cart_summary:   cart.to_summary_text,
      total:          cart.total,
      pricing_mode:   settings.default_pricing_mode,
      pricing_value:  settings.default_pricing_value
    )

    cart.items.each_with_index do |item, index|
      # Name, price and unit come from the cart, not from a fresh Product read:
      # cart.total already sums the add-time price, so this keeps
      # order.total == order.items.sum(&:subtotal) even if an admin changed the
      # price while the item sat in someone's session.
      order.items.build(
        product:      products[item.product_id],
        product_name: item.name,
        unit_price:   item.price,
        unit:         item.unit,
        quantity:     item.quantity,
        weight:       item.weight,
        position:     index
      )
    end

    order
  end

  def cost_calculated?
    cost_calculated_at.present?
  end

  # The cost, suggested price and shopping list are a snapshot of the items at
  # calculation time; this says the items have moved on since.
  def cost_stale?
    cost_calculated? && items_changed_at.present? && items_changed_at > cost_calculated_at
  end

  # Created before orders carried structured items: there is nothing to cost
  # until an admin adds the lines by hand.
  def legacy?
    items.none? && cart_summary.present?
  end

  def realized_margin
    return nil unless total.to_d.positive? && total_cost.present?

    (BigDecimal(total.to_s) - BigDecimal(total_cost.to_s)) / BigDecimal(total.to_s) * 100
  end
end
