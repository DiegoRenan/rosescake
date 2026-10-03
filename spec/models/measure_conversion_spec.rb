require "rails_helper"

RSpec.describe MeasureConversion do
  describe "validations" do
    subject { build(:measure_conversion) }

    it { is_expected.to validate_inclusion_of(:measure).in_array(KitchenMeasure::CODES) }
    it { is_expected.to validate_inclusion_of(:unit).in_array(KitchenMeasure::TARGET_UNITS) }
    it { is_expected.to validate_numericality_of(:quantity).is_greater_than(0) }

    it "keeps one default per measure" do
      create(:measure_conversion, measure: "xicara", quantity: 240)
      duplicate = build(:measure_conversion, measure: "xicara", quantity: 250)

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:measure].join).to include("já tem conversão")
    end

    it "keeps one exception per measure and ingredient" do
      sugar = create(:ingredient, base_unit: "kg")
      create(:measure_conversion, :for_ingredient, ingredient: sugar)

      expect(build(:measure_conversion, :for_ingredient, ingredient: sugar)).not_to be_valid
    end

    it "rejects an exception in another dimension than the ingredient's" do
      flour = create(:ingredient, base_unit: "kg")
      conversion = build(:measure_conversion, ingredient: flour, quantity: 15, unit: "ml")

      expect(conversion).not_to be_valid
      expect(conversion.errors[:unit].join).to include("não é compatível")
    end
  end

  describe ".ensure_defaults!" do
    it "creates the missing defaults from the registry and keeps the edited ones" do
      create(:measure_conversion, measure: "colher_sopa", quantity: 14, unit: "ml")

      described_class.ensure_defaults!

      expect(described_class.defaults.count).to eq(KitchenMeasure::CODES.size)
      expect(described_class.defaults.find_by(measure: "colher_sopa").quantity).to eq(14)
      expect(described_class.defaults.find_by(measure: "xicara").quantity).to eq(240)
    end
  end

  describe "changing a default used by recipe items" do
    let(:milk) { create(:ingredient, base_unit: "l") }
    let!(:default) { create(:measure_conversion, measure: "colher_sopa", quantity: 15, unit: "ml") }

    before { create(:recipe_item, component: milk, quantity: 2, unit: "colher_sopa") }

    it "allows another quantity in the same unit" do
      expect(default.update(quantity: 14)).to be(true)
    end

    it "blocks a unit that would leave the items unconvertible" do
      expect(default.update(unit: "g")).to be(false)
      expect(default.errors[:base].join).to include("deixaria sem conversão")
    end

    it "ignores items covered by an exception of their own ingredient" do
      sugar = create(:ingredient, base_unit: "kg")
      create(:measure_conversion, :for_ingredient, ingredient: sugar)
      create(:recipe_item, component: sugar, quantity: 1, unit: "colher_sopa")

      expect(default.update(quantity: 16)).to be(true)
    end
  end

  describe "destroying" do
    it "never removes a default" do
      default = create(:measure_conversion)

      expect(default.destroy).to be(false)
      expect(default.errors[:base].join).to include("não pode ser removida")
    end

    it "removes an exception whose items still convert through the default" do
      sugar = create(:ingredient, base_unit: "kg")
      create(:measure_conversion, measure: "colher_sopa", quantity: 12, unit: "g")
      exception = create(:measure_conversion, :for_ingredient, ingredient: sugar, quantity: 13)
      create(:recipe_item, component: sugar, quantity: 1, unit: "colher_sopa")

      expect(exception.destroy).to be_truthy
    end

    it "keeps an exception the items depend on" do
      flour = create(:ingredient, base_unit: "kg")
      exception = create(:measure_conversion, :for_ingredient, ingredient: flour, quantity: 7.5)
      create(:recipe_item, component: flour, quantity: 2, unit: "colher_sopa")

      expect(exception.destroy).to be(false)
      expect(exception.errors[:base].join).to include("deixaria sem conversão")
    end
  end

  describe MeasureConversion::Table do
    it "prefers the ingredient's exception over the default" do
      sugar = create(:ingredient, base_unit: "kg")
      milk = create(:ingredient, base_unit: "l")
      create(:measure_conversion, measure: "colher_sopa", quantity: 15, unit: "ml")
      create(:measure_conversion, :for_ingredient, ingredient: sugar, quantity: 12)

      table = described_class.load

      expect(table.resolve(2, measure: "colher_sopa", ingredient: sugar)).to eq([ BigDecimal("24"), "g" ])
      expect(table.resolve(2, measure: "colher_sopa", ingredient: milk)).to eq([ BigDecimal("30"), "ml" ])
    end

    it "falls back to the registry while a default row is missing" do
      expect(described_class.new([]).default_for("xicara")).to eq([ BigDecimal("240"), "ml" ])
    end

    it "tells whether the measure reaches the ingredient's base unit" do
      flour = create(:ingredient, base_unit: "kg")
      table = described_class.new([])

      expect(table.convertible?("colher_sopa", flour)).to be(false)
      expect(table.convertible?("pitada", flour)).to be(true)
    end
  end
end
