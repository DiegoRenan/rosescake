class Cart
  # `weight` is the kg picked for a product sold by weight, nil otherwise. The
  # same cake at 1,5 kg and at 2 kg are two lines, so a line is found by `key`,
  # which carries the weight in grams ("12-1500"): a dot in a URL id would be
  # read as a format.
  CartItem = Data.define(:product_id, :name, :price, :unit, :quantity, :weight) do
    def initialize(weight: nil, **rest)
      super
    end

    def key
      weight ? "#{product_id}-#{(weight * 1000).to_i}" : product_id.to_s
    end

    def by_weight?
      !weight.nil?
    end

    # `price` is per kg for a line sold by weight.
    def subtotal
      price * quantity * (weight || 1)
    end

    def to_h
      { product_id: product_id, name: name, price: price.to_s, unit: unit, quantity: quantity,
        weight: weight&.to_s }
    end
  end

  def initialize(session_data = [])
    @items = (session_data || []).map do |item|
      CartItem.new(
        product_id: item["product_id"],
        name:       item["name"],
        price:      BigDecimal(item["price"].to_s),
        unit:       item["unit"],
        quantity:   item["quantity"].to_i,
        weight:     item["weight"].presence && BigDecimal(item["weight"].to_s)
      )
    end
  end

  # `weight` is required for a product sold by weight and ignored otherwise;
  # the caller checks it is one of the product's options.
  def add(product, quantity = nil, weight: nil)
    weight = product.by_weight? ? BigDecimal(weight.to_s) : nil
    quantity = product.by_weight? ? [ quantity.to_i, 1 ].max : [ quantity.to_i, product.min_quantity ].max
    line = CartItem.new(product_id: product.id, name: product.name, price: product.price,
                        unit: product.by_weight? ? "kg" : product.unit, quantity: quantity, weight: weight)

    existing = @items.find { |i| i.key == line.key }
    if existing
      @items = @items.map { |i| i.key == line.key ? i.with(quantity: i.quantity + quantity) : i }
    else
      @items << line
    end
  end

  def set_quantity(key, quantity)
    quantity = quantity.to_i
    return remove(key) if quantity <= 0

    @items = @items.map { |i| i.key == key.to_s ? i.with(quantity: quantity) : i }
  end

  def remove(key)
    @items.reject! { |i| i.key == key.to_s }
  end

  # Every line of a product, whatever weight was picked.
  def remove_product(product_id)
    @items.reject! { |i| i.product_id == product_id }
  end

  # What came of putting an earlier order back in the cart: the names that could
  # not go in, and those whose price is no longer the one in that order.
  Repeat = Data.define(:left_out, :repriced)

  # Puts an earlier order's lines back in the cart at today's prices (the
  # customer's answer, 10/10/2026). A line stays out when its product left the
  # menu, or when it was sold by weight and that weight is no longer offered.
  def add_order(order)
    products = Product.active.where(id: order.items.filter_map(&:product_id)).index_by(&:id)
    left_out = []
    repriced = []

    order.items.each do |item|
      product = products[item.product_id]
      if product.nil? || (product.by_weight? && !product.weight_option?(item.weight))
        left_out << item.product_name
        next
      end

      add(product, item.quantity, weight: item.weight)
      repriced << product.name if product.price != item.unit_price
    end

    Repeat.new(left_out: left_out.uniq, repriced: repriced.uniq)
  end

  # Product ids in the cart that no longer point at an active product, either
  # because an admin deactivated it or because it was deleted, while the item
  # sat in someone's session. One query, and the caller decides what to do.
  def unavailable_product_ids
    return [] if empty?

    cart_ids = @items.map(&:product_id).uniq
    cart_ids - Product.active.where(id: cart_ids).pluck(:id)
  end

  # Drops the lines whose product is no longer on offer and returns their
  # names, so the caller can tell the customer what left the cart.
  def drop_unavailable_items
    unavailable = unavailable_product_ids
    return [] if unavailable.empty?

    names = @items.select { |i| unavailable.include?(i.product_id) }.map(&:name).uniq
    unavailable.each { |product_id| remove_product(product_id) }
    names
  end

  def items
    @items.dup.freeze
  end

  def total
    @items.sum(&:subtotal)
  end

  def empty?
    @items.empty?
  end

  def count
    @items.sum(&:quantity)
  end

  def to_session
    @items.map(&:to_h)
  end

  def to_summary_text
    @items.map do |i|
      formatted_total = ActionController::Base.helpers.number_to_currency(
        i.subtotal, unit: "R$", separator: ",", delimiter: "."
      )
      "#{i.quantity}x #{i.name} (#{i.by_weight? ? "#{Cart.format_kg(i.weight)} kg" : i.unit}) - #{formatted_total}"
    end.join("\n")
  end

  # "1,5" — the weight as the customer picked it, without trailing zeros.
  def self.format_kg(weight)
    ActionController::Base.helpers.number_with_precision(weight, precision: 3, strip_insignificant_zeros: true,
                                                                  separator: ",", delimiter: ".")
  end
end
