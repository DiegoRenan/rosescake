require "rails_helper"

RSpec.describe "OrderRepeats" do
  let(:user) { create(:user) }
  let(:order) { create(:order, user: user) }

  before { sign_in user }

  # The test session keeps the cart as written (symbol keys), not as it comes
  # back from the cookie.
  def cart
    Cart.new(session[:cart]&.map(&:stringify_keys))
  end

  describe "POST /orders/:order_id/repeat" do
    it "puts the order's items back in the cart at today's prices" do
      product = create(:product, name: "Brigadeiro", price: "3.00", min_quantity: 25)
      create(:order_item, order: order, product: product, product_name: "Brigadeiro", unit_price: "2.50", quantity: 50)

      post order_repeat_path(order)

      expect(response).to redirect_to(new_order_path)
      expect(cart.items.map { |item| [ item.name, item.quantity, item.price ] }).to eq([ [ "Brigadeiro", 50, BigDecimal("3.00") ] ])
      expect(flash[:notice]).to include("preços de hoje").and include("Mudou o preço de Brigadeiro")
    end

    it "does not mention a price that did not change" do
      product = create(:product, price: "49.90")
      create(:order_item, order: order, product: product, unit_price: "49.90")

      post order_repeat_path(order)

      expect(flash[:notice]).not_to include("Mudou o preço")
    end

    it "keeps the weight of a cake sold by kg" do
      cake = create(:product, :by_weight, name: "Bolo de Nozes")
      create(:order_item, order: order, product: cake, product_name: "Bolo de Nozes", unit: "kg", unit_price: "106.70", weight: "2.5")

      post order_repeat_path(order)

      expect(cart.items.map(&:weight)).to eq([ BigDecimal("2.5") ])
    end

    it "leaves out what is no longer on offer and says so" do
      kept = create(:product, name: "Brigadeiro")
      gone = create(:product, name: "Bolo de Morango", active: false)
      cake = create(:product, :by_weight, name: "Bolo de Nozes")
      create(:order_item, order: order, product: kept, product_name: "Brigadeiro")
      create(:order_item, order: order, product: gone, product_name: "Bolo de Morango")
      create(:order_item, order: order, product: cake, product_name: "Bolo de Nozes", unit: "kg", weight: "6")

      post order_repeat_path(order)

      expect(cart.items.map(&:name)).to eq([ "Brigadeiro" ])
      expect(response).to redirect_to(new_order_path)
      expect(flash[:alert]).to eq("Bolo de Morango e Bolo de Nozes ficaram de fora: saíram do cardápio ou o peso pedido não está mais disponível.")
    end

    it "stays on the order when nothing can be repeated" do
      item = create(:order_item, order: order, product_name: "Bolo de Morango")
      item.product.update!(active: false)

      post order_repeat_path(order)

      expect(response).to redirect_to(order_path(order))
      expect(flash[:alert]).to start_with("Bolo de Morango ficou de fora")
      expect(cart).to be_empty
    end

    it "does not repeat another customer's order" do
      other = create(:order)

      post order_repeat_path(other)

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "GET /orders/:id" do
    it "offers to order again" do
      create(:order_item, order: order)

      get order_path(order)

      expect(response.body).to include("Pedir de novo").and include(order_repeat_path(order))
    end

    it "does not offer it for an old order without items" do
      get order_path(order)

      expect(response.body).not_to include("Pedir de novo")
    end
  end
end
