require "rails_helper"

RSpec.describe Cart do
  let(:product) { create(:product, price: 10.0, unit: "fatia", min_quantity: 2) }

  describe "#initialize" do
    it "starts empty when given nil" do
      expect(described_class.new(nil)).to be_empty
    end

    it "rebuilds items from session data" do
      cart = described_class.new([
        { "product_id" => 1, "name" => "Bolo", "price" => "25.5", "unit" => "unidade", "quantity" => "3" }
      ])

      item = cart.items.first
      expect(item.product_id).to eq(1)
      expect(item.price).to eq(BigDecimal("25.5"))
      expect(item.quantity).to eq(3)
    end
  end

  describe "#add" do
    it "adds a new product, enforcing the product's minimum quantity" do
      cart = described_class.new
      cart.add(product, 1)

      expect(cart.items.size).to eq(1)
      expect(cart.items.first.quantity).to eq(2)
    end

    it "uses the requested quantity when above the minimum" do
      cart = described_class.new
      cart.add(product, 5)

      expect(cart.items.first.quantity).to eq(5)
    end

    it "increments the quantity of an existing product" do
      cart = described_class.new
      cart.add(product, 2)
      cart.add(product, 3)

      expect(cart.items.size).to eq(1)
      expect(cart.items.first.quantity).to eq(5)
    end
  end

  describe "#set_quantity" do
    it "replaces the quantity of an existing product" do
      cart = described_class.new
      cart.add(product, 4)
      cart.set_quantity(product.id, 2)

      expect(cart.items.size).to eq(1)
      expect(cart.items.first.quantity).to eq(2)
    end

    it "removes the item when the quantity is zero" do
      cart = described_class.new
      cart.add(product, 4)
      cart.set_quantity(product.id, 0)

      expect(cart).to be_empty
    end

    it "removes the item when the quantity is negative" do
      cart = described_class.new
      cart.add(product, 4)
      cart.set_quantity(product.id, -1)

      expect(cart).to be_empty
    end
  end

  describe "#remove" do
    it "removes the matching product" do
      cart = described_class.new
      cart.add(product, 2)
      cart.remove(product.id)

      expect(cart).to be_empty
    end
  end

  describe "#unavailable_product_ids" do
    it "is empty for an empty cart" do
      expect(described_class.new.unavailable_product_ids).to eq([])
    end

    it "is empty while every product in the cart is still active" do
      cart = described_class.new
      cart.add(product, 2)

      expect(cart.unavailable_product_ids).to eq([])
    end

    it "reports a product deactivated after it went into the cart" do
      cart = described_class.new
      cart.add(product, 2)
      product.update!(active: false)

      expect(cart.unavailable_product_ids).to contain_exactly(product.id)
    end

    it "reports a product deleted after it went into the cart" do
      cart = described_class.new
      cart.add(product, 2)
      product_id = product.id
      product.destroy!

      expect(cart.unavailable_product_ids).to contain_exactly(product_id)
    end

    it "reports only the unavailable products, leaving the active ones out" do
      other = create(:product, min_quantity: 1)
      cart = described_class.new
      cart.add(product, 2)
      cart.add(other, 1)
      product.update!(active: false)

      expect(cart.unavailable_product_ids).to contain_exactly(product.id)
    end
  end

  describe "#items" do
    it "returns a frozen copy that cannot mutate internal state" do
      cart = described_class.new
      cart.add(product, 2)

      expect(cart.items).to be_frozen
      expect { cart.items << :extra }.to raise_error(FrozenError)
      expect(cart.items.size).to eq(1)
    end
  end

  describe "#total" do
    it "sums the subtotal of every item" do
      cart = described_class.new
      cart.add(product, 2) # 10.0 * 2 = 20.0

      expect(cart.total).to eq(BigDecimal("20.0"))
    end
  end

  describe "#count" do
    it "sums the quantity across items" do
      other = create(:product, price: 5.0, min_quantity: 1)
      cart = described_class.new
      cart.add(product, 2)
      cart.add(other, 3)

      expect(cart.count).to eq(5)
    end
  end

  describe "#to_session" do
    it "serializes items to plain hashes round-trippable through a session" do
      cart = described_class.new
      cart.add(product, 2)

      restored = described_class.new(cart.to_session.map { |h| h.transform_keys(&:to_s) })
      expect(restored.items.first.product_id).to eq(product.id)
      expect(restored.items.first.quantity).to eq(2)
    end
  end

  describe "#to_summary_text" do
    it "renders a human-readable line per item" do
      cart = described_class.new
      cart.add(product, 2)

      expect(cart.to_summary_text).to include("2x #{product.name}")
      expect(cart.to_summary_text).to include("R$")
    end
  end
end
