require "rails_helper"

RSpec.describe Order do
  describe "validations" do
    subject { build(:order) }

    it { is_expected.to belong_to(:user).optional }
    it { is_expected.to have_many(:items).dependent(:destroy) }
    it { is_expected.to validate_inclusion_of(:status).in_array(Order::STATUSES) }
    it { is_expected.to validate_inclusion_of(:pricing_mode).in_array(Order::PRICING_MODES) }

    it "allows a nil people count but not a zero one" do
      expect(build(:order, people_count: nil)).to be_valid
      expect(build(:order, people_count: 0)).not_to be_valid
    end

    it "asks a new order for the customer's name but not for a phone" do
      expect(build(:order, customer_name: "")).not_to be_valid
      expect(build(:order, customer_phone: nil)).to be_valid
    end

    it "asks a new order where to deliver it, with complement and instructions optional" do
      %i[delivery_zip delivery_street delivery_number delivery_neighborhood delivery_city delivery_state].each do |field|
        expect(build(:order, field => "")).not_to be_valid, "expected #{field} to be required"
      end
      expect(build(:order, delivery_complement: nil, delivery_instructions: nil)).to be_valid
    end

    it "does not ask a manual order, entered for a customer with no account, for an address" do
      order = build(:order, user: nil, delivery_zip: nil, delivery_street: nil, delivery_number: nil,
                            delivery_neighborhood: nil, delivery_city: nil, delivery_state: nil)

      expect(order).to be_manual
      expect(order).to be_valid
    end

    it "keeps the CEP as digits and the state as an upper-case abbreviation" do
      order = build(:order, delivery_zip: "01310-100", delivery_state: " sp ")

      expect(order.delivery_zip).to eq("01310100")
      expect(order.delivery_state).to eq("SP")
      expect(build(:order, delivery_zip: "0131010")).not_to be_valid
      expect(build(:order, delivery_state: "São Paulo")).not_to be_valid
    end

    it "still lets an order placed before the address was asked change status" do
      order = create(:order)
      order.update_columns(delivery_zip: nil, delivery_street: nil, delivery_number: nil,
                           delivery_neighborhood: nil, delivery_city: nil, delivery_state: nil)

      expect(order.update(status: "contacted")).to be(true)
    end

    it "still lets an order placed before the name was asked change status" do
      order = create(:order)
      order.update_columns(customer_name: nil)

      expect(order.update(status: "contacted")).to be(true)
    end
  end

  describe "#legacy?" do
    it "is true for an order with a summary but no items" do
      expect(create(:order)).to be_legacy
    end

    it "is false once the order has items" do
      order = create(:order)
      create(:order_item, order: order)

      expect(order.reload).not_to be_legacy
    end
  end

  describe "#cost_calculated?" do
    it "is false until a calculation is stored" do
      expect(build(:order)).not_to be_cost_calculated
    end
  end

  describe "#cost_stale?" do
    let(:order) { create(:order, cost_calculated_at: 1.hour.ago) }

    it "is false before any calculation" do
      order = create(:order)
      create(:order_item, order: order)

      expect(order.reload).not_to be_cost_stale
    end

    it "is false when the items have not changed since the calculation" do
      order.update!(items_changed_at: 2.hours.ago)

      expect(order).not_to be_cost_stale
    end

    it "is true once an item is added after the calculation" do
      create(:order_item, order: order)

      expect(order.reload).to be_cost_stale
    end

    it "is true once an item is changed after the calculation" do
      item = create(:order_item, order: order)
      order.update!(cost_calculated_at: Time.current, items_changed_at: 1.hour.ago)

      item.update!(quantity: 3)

      expect(order.reload).to be_cost_stale
    end

    it "is true once an item is removed after the calculation" do
      item = create(:order_item, order: order)
      order.update!(cost_calculated_at: Time.current, items_changed_at: 1.hour.ago)

      item.destroy!

      expect(order.reload).to be_cost_stale
    end

    it "does not count a status change" do
      order.update!(status: "confirmed")

      expect(order).not_to be_cost_stale
    end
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
        customer_name: "Ana Souza", customer_phone: "",
        delivery_zip: "01310-100", delivery_street: "Avenida Paulista", delivery_number: "1000",
        delivery_neighborhood: "Bela Vista", delivery_city: "São Paulo", delivery_state: "SP",
        message: "Para uma festa", event_date: "2026-07-01"
      })

      expect(order.user).to eq(user)
      expect(order.customer_name).to eq("Ana Souza")
      expect(order.customer_phone).to be_nil
      expect(order.delivery_address_lines).to eq([ "Avenida Paulista, 1000", "Bela Vista — São Paulo/SP", "CEP 01310-100" ])
      expect(order.message).to eq("Para uma festa")
      expect(order.cart_summary).to include(product.name)
      expect(order.total).to eq(cart.total)
      expect(order).to be_valid
    end

    it "builds one item per cart line, snapshotting name and price" do
      product = create(:product, name: "Bolo de Cenoura", price: "59.90", unit: "unidade")
      cart = Cart.new
      cart.add(product, 2)

      order = Order.from_cart(cart, create(:user), {})

      expect(order.items.size).to eq(1)
      item = order.items.first
      expect(item.product).to eq(product)
      expect(item.product_name).to eq("Bolo de Cenoura")
      expect(item.unit_price).to eq(BigDecimal("59.90"))
      expect(item.quantity).to eq(2)
      expect(order.total).to eq(order.items.sum(&:subtotal))
    end

    it "keeps the cart price even when the product price changed meanwhile" do
      product = create(:product, price: "50.00")
      cart = Cart.new
      cart.add(product, 1)
      product.update!(price: "80.00")

      order = Order.from_cart(cart, create(:user), {})

      expect(order.items.first.unit_price).to eq(BigDecimal("50.00"))
      expect(order.total).to eq(order.items.sum(&:subtotal))
    end

    it "inherits the pricing defaults from the site settings" do
      SiteSetting.instance.update!(default_pricing_mode: "markup", default_pricing_value: "2.8")
      cart = Cart.new
      cart.add(create(:product), 1)

      order = Order.from_cart(cart, create(:user), {})

      expect(order.pricing_mode).to eq("markup")
      expect(order.pricing_value).to eq(BigDecimal("2.8"))
    end
  end

  describe ".in_progress and .past" do
    it "splits orders by status and event date" do
      upcoming = create(:order, event_date: Date.current)
      undated = create(:order, event_date: nil)
      happened = create(:order, event_date: Date.yesterday)
      cancelled = create(:order, status: "cancelled", event_date: Date.tomorrow)
      delivered = create(:order, status: "completed", event_date: Date.current)

      expect(described_class.in_progress).to contain_exactly(upcoming, undated)
      expect(described_class.past).to contain_exactly(happened, cancelled, delivered)
    end
  end

  describe ".undated_open" do
    it "is the pending and contacted orders with no event date" do
      pending = create(:order, status: "pending", event_date: nil)
      contacted = create(:order, status: "contacted", event_date: nil)
      create(:order, status: "confirmed", event_date: nil)
      create(:order, status: "pending", event_date: Date.current)

      expect(described_class.undated_open).to contain_exactly(pending, contacted)
    end
  end
end
