require "rails_helper"

RSpec.describe Orders::PlaceOrder do
  # An account from before sign up asked for a name and phone.
  let(:user) { create(:user).tap { |user| user.update_columns(name: nil, phone: nil) } }
  let(:params) { { customer_name: "Ana Souza", customer_phone: "(11) 98765-4321",
                     delivery_zip: "01310-100", delivery_street: "Avenida Paulista", delivery_number: "1000",
                     delivery_neighborhood: "Bela Vista", delivery_city: "São Paulo", delivery_state: "SP",
                     event_date: "2026-12-20" } }

  def cart_with(*products)
    Cart.new.tap { |cart| products.each { |product| cart.add(product, product.min_quantity) } }
  end

  it "places the order from the cart and fills the account's blank contact" do
    product = create(:product, name: "Brigadeiro", price: "2.50", min_quantity: 25)

    result = described_class.call(cart: cart_with(product), user: user, params: params)

    expect(result).to be_placed
    expect(result.order).to be_persisted
    expect(result.order.items.map(&:product_name)).to eq([ "Brigadeiro" ])
    expect(result.order.total).to eq(BigDecimal("62.50"))
    expect(user.reload).to have_attributes(name: "Ana Souza", phone: "(11) 98765-4321")
    expect(result.removed).to be_empty
  end

  it "saves the address as the account's default only when asked" do
    described_class.call(cart: cart_with(create(:product)), user: user, params: params)
    expect(user.reload).not_to be_default_address

    described_class.call(cart: cart_with(create(:product)), user: user, params: params.merge(save_address: "1"))
    expect(user.reload).to have_attributes(address_zip: "01310100", address_street: "Avenida Paulista",
                                           address_city: "São Paulo", address_state: "SP")
  end

  it "leaves out what left the menu and names it" do
    kept = create(:product, name: "Brigadeiro")
    gone = create(:product, name: "Bolo de Morango")
    cart = cart_with(kept, gone)
    gone.update!(active: false)

    result = described_class.call(cart: cart, user: user, params: params)

    expect(result).to be_placed
    expect(result.removed).to eq([ "Bolo de Morango" ])
    expect(result.order.items.map(&:product_name)).to eq([ "Brigadeiro" ])
    expect(cart.items.map(&:name)).to eq([ "Brigadeiro" ])
  end

  it "does not build an order when the pruning empties the cart" do
    gone = create(:product, name: "Bolo de Morango")
    cart = cart_with(gone)
    gone.update!(active: false)

    result = nil
    expect { result = described_class.call(cart: cart, user: user, params: params) }.not_to change(Order, :count)

    expect(result).to be_empty_cart
    expect(result.order).to be_nil
    expect(result.removed).to eq([ "Bolo de Morango" ])
  end

  it "returns the unsaved order with its errors and keeps the cart" do
    cart = cart_with(create(:product))

    result = described_class.call(cart: cart, user: user, params: params.merge(customer_name: ""))

    expect(result).not_to be_placed
    expect(result).not_to be_empty_cart
    expect(result.order).not_to be_persisted
    expect(result.order.errors).to include(:customer_name)
    expect(cart).not_to be_empty
    expect(user.reload.name).to be_nil
  end
end
