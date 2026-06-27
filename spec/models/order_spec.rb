require "rails_helper"

RSpec.describe Order do
  describe "validations" do
    subject { build(:order) }

    it { is_expected.to belong_to(:user) }
    it { is_expected.to validate_inclusion_of(:status).in_array(Order::STATUSES) }
  end

  describe "factory" do
    it "builds a valid order" do
      expect(build(:order)).to be_valid
    end
  end

  describe ".recent" do
    it "orders by created_at descending" do
      old = create(:order, created_at: 2.days.ago)
      fresh = create(:order, created_at: 1.hour.ago)

      expect(Order.recent).to eq([ fresh, old ])
    end
  end

  describe ".from_cart" do
    it "builds an order from cart contents, the user and params" do
      user = create(:user)
      product = create(:product)
      cart = Cart.new
      cart.add(product, product.min_quantity)

      order = Order.from_cart(cart, user, {
        message: "Para uma festa", event_date: "2026-07-01"
      })

      expect(order.user).to eq(user)
      expect(order.message).to eq("Para uma festa")
      expect(order.cart_summary).to include(product.name)
      expect(order.total).to eq(cart.total)
      expect(order).to be_valid
    end
  end
end
