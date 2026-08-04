require "rails_helper"

RSpec.describe Recipe do
  describe "associations" do
    it { is_expected.to have_many(:items).dependent(:destroy) }
  end

  describe "validations" do
    subject { build(:recipe) }

    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_uniqueness_of(:name).case_insensitive }
    it { is_expected.to validate_numericality_of(:yield_quantity).is_greater_than(0) }
    it { is_expected.to validate_inclusion_of(:yield_unit).in_array(MeasurementUnit::CODES) }
  end

  describe "factory" do
    it "builds a valid recipe" do
      expect(build(:recipe)).to be_valid
    end
  end

  describe "scopes" do
    it ".active returns only active recipes" do
      active = create(:recipe, active: true)
      create(:recipe, active: false)
      expect(described_class.active).to contain_exactly(active)
    end
  end

  describe "#descendant_recipe_ids" do
    it "is empty for a recipe with no sub-recipes" do
      expect(create(:recipe).descendant_recipe_ids).to be_empty
    end

    it "walks the whole chain" do
      grandchild = create(:recipe)
      child = create(:recipe)
      parent = create(:recipe)
      create(:recipe_item, :for_recipe, recipe: child, component: grandchild)
      create(:recipe_item, :for_recipe, recipe: parent, component: child)

      expect(parent.descendant_recipe_ids).to contain_exactly(child.id, grandchild.id)
    end

    it "terminates against data that is already cyclic" do
      first = create(:recipe)
      second = create(:recipe)
      create(:recipe_item, :for_recipe, recipe: first, component: second)
      # Written straight to the table: the validation that normally prevents this
      # is exactly what relies on the walk terminating.
      described_class.connection.execute(<<~SQL.squish)
        INSERT INTO recipe_items (recipe_id, component_type, component_id, quantity, unit,
                                  measured_cooked, position, created_at, updated_at)
        VALUES (#{second.id}, 'Recipe', #{first.id}, 1, 'porcao', false, 0, NOW(), NOW())
      SQL

      ids = Timeout.timeout(5) { first.descendant_recipe_ids }

      expect(ids).to contain_exactly(first.id, second.id)
    end
  end

  describe "#total_cost" do
    it "sums the exploded ingredient lines" do
      recipe = create(:recipe, yield_quantity: 10, yield_unit: "porcao")
      ingredient = create(:ingredient, base_unit: "kg")
      create(:purchase, ingredient: ingredient, quantity: 5, unit: "kg", amount_paid: "32.00")
      create(:recipe_item, recipe: recipe, component: ingredient, quantity: 1, unit: "kg")

      expect(recipe.total_cost).to eq(BigDecimal("6.40"))
    end
  end

  describe "#cost_per_yield" do
    it "divides the total cost by the yield" do
      recipe = create(:recipe, yield_quantity: 10, yield_unit: "porcao")
      ingredient = create(:ingredient, base_unit: "kg")
      create(:purchase, ingredient: ingredient, quantity: 5, unit: "kg", amount_paid: "32.00")
      create(:recipe_item, recipe: recipe, component: ingredient, quantity: 1, unit: "kg")

      expect(recipe.cost_per_yield).to eq(BigDecimal("0.64"))
    end
  end
end
