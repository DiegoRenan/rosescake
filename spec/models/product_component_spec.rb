require "rails_helper"

RSpec.describe ProductComponent do
  describe "associations" do
    it { is_expected.to belong_to(:product) }
    it { is_expected.to belong_to(:component) }
  end

  describe "validations" do
    subject { build(:product_component) }

    it { is_expected.to validate_numericality_of(:quantity).is_greater_than(0) }
    it { is_expected.to validate_inclusion_of(:unit).in_array(MeasurementUnit::CODES) }
    it { is_expected.to validate_inclusion_of(:basis).in_array(described_class::BASES) }
    it { is_expected.to validate_inclusion_of(:component_type).in_array(described_class::COMPONENT_TYPES) }

    it "rejects a second line for the same component" do
      product = create(:product)
      recipe = create(:recipe, yield_unit: "porcao")
      create(:product_component, :for_recipe, product: product, component: recipe)

      duplicate = build(:product_component, :for_recipe, product: product, component: recipe)

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:component_id].join).to include("já faz parte")
    end

    it "rejects a unit from another dimension than the component's" do
      component = build(:product_component, component: create(:ingredient, base_unit: "kg"), unit: "l")

      expect(component).not_to be_valid
      expect(component.errors[:unit].join).to include("não é compatível")
    end

    it "refuses to add an incomplete recipe" do
      recipe = create(:recipe, :incomplete, yield_unit: "porcao")

      component = build(:product_component, :for_recipe, component: recipe)

      expect(component).not_to be_valid
      expect(component.errors[:component_id].join).to include("está incompleta")
    end

    it "allows adding a recipe under review" do
      recipe = create(:recipe, :review, yield_unit: "porcao")

      expect(build(:product_component, :for_recipe, component: recipe)).to be_valid
    end

    it "keeps an existing line valid after its recipe becomes incomplete" do
      recipe = create(:recipe, yield_unit: "porcao")
      component = create(:product_component, :for_recipe, component: recipe)

      recipe.update!(status: "incomplete")

      # The rule is about adding, not about staying: the product keeps the
      # recipe and must remain editable.
      expect(component.reload).to be_valid
      expect { component.update!(quantity: 2) }.not_to raise_error
    end

    it "never blocks an incomplete ingredient-backed line" do
      expect(build(:product_component, :for_ingredient)).to be_valid
    end
  end

  describe "factory" do
    it "builds a valid component for an ingredient" do
      expect(build(:product_component, :for_ingredient)).to be_valid
    end

    it "builds a valid component for a recipe" do
      expect(build(:product_component, :for_recipe)).to be_valid
    end
  end

  describe "#per_person?" do
    it "is true only for the per_person basis" do
      expect(build(:product_component, :per_person)).to be_per_person
      expect(build(:product_component, basis: "fixed")).not_to be_per_person
    end
  end
end
