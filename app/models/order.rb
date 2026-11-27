class Order < ApplicationRecord
  include RefreshesAdminDashboard

  # "completed" is delivered: the order is done.
  STATUSES = %w[pending contacted confirmed completed cancelled].freeze
  # Statuses that close an order: nothing more happens to it.
  CLOSED_STATUSES = %w[completed cancelled].freeze
  # "margin" is profit as a share of the selling price, "markup" a multiplier on
  # the cost. See Costing::OrderCost for why they are not interchangeable.
  PRICING_MODES = %w[margin markup].freeze
  # The order keeps its own copy of the address (`delivery_*`), taken from the
  # form or a saved Address, so later edits to that Address leave it alone.
  DELIVERY_ATTRIBUTES = Address::FIELDS.map { |field| :"delivery_#{field}" }.freeze

  # Nil for an order an admin entered by hand for a customer with no account.
  belongs_to :user, optional: true
  has_many :items, -> { ordered }, class_name: "OrderItem", dependent: :destroy, inverse_of: :order

  validates :status, inclusion: { in: STATUSES }
  validates :pricing_mode, inclusion: { in: PRICING_MODES }
  validates :pricing_value, numericality: { greater_than: 0 }
  validates :people_count, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
  # Only on create: orders placed before checkout asked for a name have none,
  # and the admin still has to move them through the statuses.
  validates :customer_name, presence: true, on: :create
  # Same reason: orders from before checkout asked where to deliver have none.
  # Complement and instructions are optional.
  # An order entered by hand (`manual?`) may be a pickup: no address needed.
  validates :delivery_zip, :delivery_street, :delivery_number, :delivery_neighborhood,
            :delivery_city, :delivery_state, presence: true, on: :create, unless: :manual?
  validates :delivery_zip, format: { with: Address::ZIP_FORMAT, message: "deve ter 8 números" }, allow_blank: true
  validates :delivery_state, format: { with: Address::STATE_FORMAT, message: "deve ser a sigla, como SP" }, allow_blank: true

  # Same normalising as Address, so a saved address and an order's copy compare equal.
  normalizes :delivery_zip, with: ->(zip) { zip.gsub(/\D/, "") }
  normalizes :delivery_state, with: ->(state) { state.strip.upcase }
  normalizes :delivery_complement, :delivery_instructions, with: ->(value) { value.strip.presence }

  # Asked at checkout: keep this address in "Meus endereços" as the default.
  # Not a column, only carried from the form to Orders::PlaceOrder.
  attribute :save_address, :boolean, default: false

  scope :recent, -> { order(created_at: :desc) }
  # "Minhas encomendas" tabs. Still on: not delivered nor cancelled, and the
  # event not past (or not set yet). Past: delivered, cancelled, or the event
  # already happened.
  scope :in_progress, -> { where.not(status: CLOSED_STATUSES).where("event_date IS NULL OR event_date >= ?", Date.current) }
  # Not closed yet, whatever the event date: what the dashboard counts.
  scope :unclosed, -> { where.not(status: CLOSED_STATUSES) }
  scope :past, -> { where(status: CLOSED_STATUSES).or(where(event_date: ...Date.current)) }
  # Not settled yet and with no event date: on no day of the admin calendar.
  # Confirmed ones are left out too: an old one may have been delivered without
  # being marked "completed".
  scope :undated_open, -> { where(event_date: nil, status: %w[pending contacted]) }

  def self.from_cart(cart, user, params)
    settings = SiteSetting.instance
    products = Product.where(id: cart.items.map(&:product_id)).index_by(&:id)

    order = new(
      user:           user,
      customer_name:  params[:customer_name],
      customer_phone: params[:customer_phone].presence,
      **DELIVERY_ATTRIBUTES.index_with { |attribute| params[attribute] },
      save_address:   params[:save_address],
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

  # Entered by an admin for a customer without an account.
  def manual?
    user.nil?
  end

  # Who the order is for: the name given, else the account's e-mail.
  def contact_label
    customer_name.presence || user&.email
  end

  # Keeps `total` equal to the sum of the lines for a manual order, whose lines
  # are added after the order exists (orders from a cart get it at checkout).
  def recalculate_total!
    update!(total: items.reload.sum(&:subtotal))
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

  def delivery_attributes
    DELIVERY_ATTRIBUTES.index_with { |attribute| self[attribute] }
  end

  # The address as it goes on a label (Address#lines). Empty for orders placed
  # before checkout asked for one.
  def delivery_address_lines
    return [] if delivery_street.blank?

    Address.new(Address::FIELDS.index_with { |field| self[:"delivery_#{field}"] }).lines
  end
end
