require "rails_helper"

RSpec.describe OrderItem do
  describe "associations" do
    it { is_expected.to belong_to(:order) }
    it { is_expected.to belong_to(:product).optional }
  end

  describe "validations" do
    subject { build(:order_item) }

    it { is_expected.to validate_presence_of(:product_name) }
    it { is_expected.to validate_numericality_of(:quantity).only_integer.is_greater_than(0) }
    it { is_expected.to validate_numericality_of(:unit_price).is_greater_than_or_equal_to(0) }
  end

  describe "factory" do
    it "builds a valid order item" do
      expect(build(:order_item)).to be_valid
    end
  end

  describe "#subtotal" do
    it "multiplies the snapshotted price by the quantity" do
      item = build(:order_item, unit_price: "49.90", quantity: 3)

      expect(item.subtotal).to eq(BigDecimal("149.70"))
    end
  end

  describe "a deleted product" do
    it "keeps the line readable" do
      item = create(:order_item, product_name: "Bolo de Cenoura", unit_price: "59.90")
      item.product.destroy

      item.reload
      expect(item.product).to be_nil
      expect(item).not_to be_product_available
      expect(item.product_name).to eq("Bolo de Cenoura")
      expect(item.subtotal).to eq(BigDecimal("59.90"))
    end
  end
end
