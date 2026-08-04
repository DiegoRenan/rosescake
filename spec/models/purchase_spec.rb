require "rails_helper"

RSpec.describe Purchase do
  describe "associations" do
    it { is_expected.to belong_to(:ingredient) }
  end

  describe "validations" do
    subject { build(:purchase) }

    it { is_expected.to validate_numericality_of(:quantity).is_greater_than(0) }
    it { is_expected.to validate_numericality_of(:amount_paid).is_greater_than_or_equal_to(0) }
    it { is_expected.to validate_presence_of(:purchased_on) }
    it { is_expected.to validate_inclusion_of(:unit).in_array(MeasurementUnit::CODES) }

    it "rejects a unit from another dimension than the ingredient's base unit" do
      purchase = build(:purchase, ingredient: build(:ingredient, base_unit: "kg"), unit: "l")

      expect(purchase).not_to be_valid
      expect(purchase.errors[:unit].join).to include("não é compatível")
    end

    it "accepts a unit within the same dimension" do
      expect(build(:purchase, ingredient: build(:ingredient, base_unit: "kg"), unit: "g")).to be_valid
    end
  end

  describe "factory" do
    it "builds a valid purchase" do
      expect(build(:purchase)).to be_valid
    end
  end

  describe "scopes" do
    it ".recent orders by date then id, both descending" do
      ingredient = create(:ingredient)
      old = create(:purchase, ingredient: ingredient, purchased_on: 2.days.ago)
      first_today = create(:purchase, ingredient: ingredient, purchased_on: Date.current)
      last_today = create(:purchase, ingredient: ingredient, purchased_on: Date.current)

      expect(described_class.recent).to eq([ last_today, first_today, old ])
    end
  end

  describe "#unit_price" do
    it "divides the amount paid by the quantity in the base unit" do
      ingredient = build(:ingredient, base_unit: "kg")
      purchase = build(:purchase, ingredient: ingredient, quantity: 12, unit: "kg", amount_paid: "720.00")

      expect(purchase.unit_price).to eq(BigDecimal("60"))
    end

    it "converts across units of the same dimension" do
      ingredient = build(:ingredient, base_unit: "ml")
      purchase = build(:purchase, ingredient: ingredient, quantity: 5, unit: "l", amount_paid: "25.00")

      expect(purchase.unit_price).to eq(BigDecimal("0.005"))
    end

    it "handles discrete units" do
      ingredient = build(:ingredient, base_unit: "unidade")
      purchase = build(:purchase, ingredient: ingredient, quantity: 30, unit: "unidade", amount_paid: "27.00")

      expect(purchase.unit_price).to eq(BigDecimal("0.9"))
    end

    it "returns a BigDecimal" do
      expect(build(:purchase).unit_price).to be_a(BigDecimal)
    end
  end
end
