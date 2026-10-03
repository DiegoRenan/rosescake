require "rails_helper"

RSpec.describe Ingredient do
  describe "associations" do
    it { is_expected.to have_many(:purchases).dependent(:destroy) }
  end

  describe "validations" do
    subject { build(:ingredient) }

    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_uniqueness_of(:name).case_insensitive }
    it { is_expected.to validate_inclusion_of(:base_unit).in_array(MeasurementUnit::CODES) }
    it { is_expected.to validate_numericality_of(:cooking_factor).is_greater_than(0) }

    it "rejects a waste percentage of 100 or more" do
      expect(build(:ingredient, waste_percentage: 100)).not_to be_valid
    end

    it "accepts a waste percentage below 100" do
      expect(build(:ingredient, waste_percentage: 99.5)).to be_valid
    end
  end

  describe "factory" do
    it "builds a valid ingredient" do
      expect(build(:ingredient)).to be_valid
    end
  end

  describe "scopes" do
    it ".active returns only active ingredients" do
      active = create(:ingredient, active: true)
      create(:ingredient, active: false)
      expect(described_class.active).to contain_exactly(active)
    end
  end

  describe "#latest_purchase" do
    it "prefers the most recent date" do
      ingredient = create(:ingredient)
      create(:purchase, ingredient: ingredient, purchased_on: 10.days.ago)
      newest = create(:purchase, ingredient: ingredient, purchased_on: Date.current)

      expect(ingredient.latest_purchase).to eq(newest)
    end

    it "breaks ties on the same date by the highest id" do
      ingredient = create(:ingredient)
      create(:purchase, ingredient: ingredient, purchased_on: Date.current, amount_paid: "100.00")
      last = create(:purchase, ingredient: ingredient, purchased_on: Date.current, amount_paid: "200.00")

      expect(ingredient.latest_purchase).to eq(last)
    end
  end

  describe "#unit_cost" do
    it "is nil when the ingredient was never purchased" do
      expect(create(:ingredient).unit_cost).to be_nil
    end

    it "uses the latest purchase" do
      ingredient = create(:ingredient, base_unit: "kg")
      create(:purchase, ingredient: ingredient, quantity: 12, unit: "kg",
                        amount_paid: "600.00", purchased_on: 1.week.ago)
      create(:purchase, ingredient: ingredient, quantity: 12, unit: "kg",
                        amount_paid: "720.00", purchased_on: Date.current)

      expect(ingredient.unit_cost).to eq(BigDecimal("60"))
    end
  end

  describe "#waste_multiplier" do
    it "is 1 without waste" do
      expect(build(:ingredient, waste_percentage: 0).waste_multiplier).to eq(BigDecimal("1"))
    end

    it "grosses up by the waste percentage" do
      expect(build(:ingredient, waste_percentage: 20).waste_multiplier).to eq(BigDecimal("1.25"))
    end
  end

  describe "changing base_unit" do
    it "is allowed within the same dimension" do
      ingredient = create(:ingredient, base_unit: "kg")
      create(:purchase, ingredient: ingredient, unit: "g", quantity: 500)

      ingredient.base_unit = "g"
      expect(ingredient).to be_valid
    end

    it "is rejected when a purchase would become unconvertible" do
      ingredient = create(:ingredient, base_unit: "kg")
      create(:purchase, ingredient: ingredient, unit: "kg")

      ingredient.base_unit = "unidade"
      expect(ingredient).not_to be_valid
      expect(ingredient.errors[:base_unit].join).to include("não pode mudar")
    end

    it "counts a recipe line in a household measure by the unit it resolves to" do
      ingredient = create(:ingredient, base_unit: "kg")
      create(:measure_conversion, :for_ingredient, ingredient: ingredient, measure: "colher_sopa", quantity: 12)
      create(:recipe_item, component: ingredient, quantity: 2, unit: "colher_sopa")

      ingredient.base_unit = "g"
      expect(ingredient).to be_valid

      ingredient.base_unit = "unidade"
      expect(ingredient).not_to be_valid
      expect(ingredient.errors[:base_unit].join).to include("não pode mudar")
    end

    it "is allowed on an ingredient with no dependent rows" do
      ingredient = create(:ingredient, base_unit: "kg")
      ingredient.base_unit = "unidade"
      expect(ingredient).to be_valid
    end
  end
end
