class Cart
  CartItem = Data.define(:product_id, :name, :price, :unit, :quantity) do
    def subtotal
      price * quantity
    end

    def to_h
      { product_id: product_id, name: name, price: price.to_s, unit: unit, quantity: quantity }
    end
  end

  def initialize(session_data = [])
    @items = (session_data || []).map do |item|
      CartItem.new(
        product_id: item["product_id"],
        name:       item["name"],
        price:      BigDecimal(item["price"].to_s),
        unit:       item["unit"],
        quantity:   item["quantity"].to_i
      )
    end
  end

  def add(product, quantity = nil)
    quantity = [ quantity.to_i, product.min_quantity ].max
    existing = @items.find { |i| i.product_id == product.id }
    if existing
      @items = @items.map do |i|
        if i.product_id == product.id
          CartItem.new(
            product_id: i.product_id,
            name: i.name,
            price: i.price,
            unit: i.unit,
            quantity: i.quantity + quantity
          )
        else
          i
        end
      end
    else
      @items << CartItem.new(
        product_id: product.id,
        name: product.name,
        price: product.price,
        unit: product.unit,
        quantity: quantity
      )
    end
  end

  def set_quantity(product_id, quantity)
    quantity = quantity.to_i
    return remove(product_id) if quantity <= 0

    @items = @items.map do |i|
      if i.product_id == product_id
        CartItem.new(
          product_id: i.product_id,
          name: i.name,
          price: i.price,
          unit: i.unit,
          quantity: quantity
        )
      else
        i
      end
    end
  end

  def remove(product_id)
    @items.reject! { |i| i.product_id == product_id }
  end

  # Product ids in the cart that no longer point at an active product, either
  # because an admin deactivated it or because it was deleted, while the item
  # sat in someone's session. One query, and the caller decides what to do.
  def unavailable_product_ids
    return [] if empty?

    cart_ids = @items.map(&:product_id)
    cart_ids - Product.active.where(id: cart_ids).pluck(:id)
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
      "#{i.quantity}x #{i.name} (#{i.unit}) - #{formatted_total}"
    end.join("\n")
  end
end
