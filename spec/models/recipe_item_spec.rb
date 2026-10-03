require "rails_helper"

RSpec.describe RecipeItem do
  describe "associations" do
    it { is_expected.to belong_to(:recipe) }
    it { is_expected.to belong_to(:component) }
  end

  describe "validations" do
    subject { build(:recipe_item) }

    it { is_expected.to validate_numericality_of(:quantity).is_greater_than(0) }
    it { is_expected.to validate_inclusion_of(:unit).in_array(MeasurementUnit::CODES + KitchenMeasure::CODES) }
    it { is_expected.to validate_inclusion_of(:component_type).in_array(described_class::COMPONENT_TYPES) }

    it "rejects a second line for the same component" do
      recipe = create(:recipe)
      ingredient = create(:ingredient, base_unit: "kg")
      create(:recipe_item, recipe: recipe, component: ingredient)

      duplicate = build(:recipe_item, recipe: recipe, component: ingredient)

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:component_id].join).to include("já faz parte")
    end
  end

  describe "factory" do
    it "builds a valid item for an ingredient" do
      expect(build(:recipe_item, :for_ingredient)).to be_valid
    end

    it "builds a valid item for a sub-recipe" do
      expect(build(:recipe_item, :for_recipe)).to be_valid
    end
  end

  describe "unit compatibility" do
    it "accepts a unit of the same dimension as the ingredient's base unit" do
      ingredient = create(:ingredient, base_unit: "kg")
      expect(build(:recipe_item, component: ingredient, quantity: 250, unit: "g")).to be_valid
    end

    it "rejects a unit from another dimension than the ingredient's" do
      ingredient = create(:ingredient, base_unit: "kg")
      item = build(:recipe_item, component: ingredient, unit: "l")

      expect(item).not_to be_valid
      expect(item.errors[:unit].join).to include("não é compatível")
    end

    it "checks a sub-recipe against its yield unit" do
      sub_recipe = create(:recipe, yield_unit: "porcao")
      item = build(:recipe_item, component: sub_recipe, unit: "kg")

      expect(item).not_to be_valid
      expect(item.errors[:unit].join).to include("não é compatível")
    end
  end

  describe "household measures" do
    it "accepts a measure that converts to the ingredient's base unit" do
      sugar = create(:ingredient, base_unit: "kg")
      create(:measure_conversion, :for_ingredient, ingredient: sugar, measure: "colher_sopa", quantity: 12)

      expect(build(:recipe_item, component: sugar, quantity: 2, unit: "colher_sopa")).to be_valid
    end

    it "accepts the default volume for a liquid" do
      milk = create(:ingredient, base_unit: "l")
      expect(build(:recipe_item, component: milk, quantity: 1, unit: "xicara")).to be_valid
    end

    it "rejects a measure the table cannot convert, pointing to the settings" do
      flour = create(:ingredient, base_unit: "kg")
      item = build(:recipe_item, component: flour, quantity: 2, unit: "colher_sopa")

      expect(item).not_to be_valid
      expect(item.errors[:unit].join).to include("Configurações")
    end

    it "flags a missing conversion as the only thing to fix" do
      flour = create(:ingredient, base_unit: "kg")
      item = build(:recipe_item, component: flour, quantity: 2, unit: "colher_sopa")

      item.validate
      expect(item.needs_conversion?).to be(true)
    end

    it "does not offer the conversion when something else is wrong too" do
      flour = create(:ingredient, base_unit: "kg")
      item = build(:recipe_item, component: flour, quantity: 0, unit: "colher_sopa")

      item.validate
      expect(item.needs_conversion?).to be(false)
    end

    it "suggests the missing exception in the ingredient's own dimension" do
      flour = create(:ingredient, base_unit: "kg")
      oil = create(:ingredient, base_unit: "l")

      flour_conversion = build(:recipe_item, component: flour, unit: "colher_sopa").missing_conversion
      expect(flour_conversion).to have_attributes(measure: "colher_sopa", ingredient: flour, unit: "g")
      expect(build(:recipe_item, component: oil, unit: "pitada").missing_conversion.unit).to eq("ml")
    end

    it "rejects a measure on a sub-recipe" do
      sub_recipe = create(:recipe, yield_unit: "porcao")
      item = build(:recipe_item, component: sub_recipe, unit: "xicara")

      expect(item).not_to be_valid
      expect(item.errors[:unit].join).to include("só vale para ingredientes")
    end
  end

  describe "cycle protection" do
    it "rejects a recipe using itself" do
      recipe = create(:recipe)
      item = build(:recipe_item, :for_recipe, recipe: recipe, component: recipe)

      expect(item).not_to be_valid
      expect(item.errors[:component_id].join).to include("própria receita")
    end

    it "rejects a cycle across three levels" do
      a = create(:recipe)
      b = create(:recipe)
      c = create(:recipe)
      create(:recipe_item, :for_recipe, recipe: a, component: b)
      create(:recipe_item, :for_recipe, recipe: b, component: c)

      closing_item = build(:recipe_item, :for_recipe, recipe: c, component: a)

      expect(closing_item).not_to be_valid
      expect(closing_item.errors[:component_id].join).to include("circular")
    end

    it "allows the same sub-recipe in two unrelated parents" do
      shared = create(:recipe)
      create(:recipe_item, :for_recipe, recipe: create(:recipe), component: shared)

      expect(build(:recipe_item, :for_recipe, recipe: create(:recipe), component: shared)).to be_valid
    end
  end

  describe "component status" do
    it "accepts a sub-recipe under review" do
      sub_recipe = create(:recipe, :review, yield_unit: "porcao")

      expect(build(:recipe_item, :for_recipe, component: sub_recipe)).to be_valid
    end

    # Only products refuse an incomplete recipe. A recipe is a work in progress
    # by nature, so nesting one is allowed.
    it "accepts an incomplete sub-recipe" do
      sub_recipe = create(:recipe, :incomplete, yield_unit: "porcao")

      expect(build(:recipe_item, :for_recipe, component: sub_recipe)).to be_valid
    end
  end
end
