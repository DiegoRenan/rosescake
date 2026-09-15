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

    it "rejects a status outside the enum" do
      recipe = build(:recipe)
      recipe.status = "bogus"

      expect(recipe).not_to be_valid
      expect(recipe.errors[:status]).to be_present
    end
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

    it ".usable returns complete and review recipes, but not incomplete ones" do
      complete = create(:recipe)
      review = create(:recipe, :review)
      create(:recipe, :incomplete)

      expect(described_class.usable).to contain_exactly(complete, review)
    end

    it ".incomplete returns only incomplete recipes" do
      incomplete = create(:recipe, :incomplete)
      create(:recipe)
      create(:recipe, :review)

      expect(described_class.incomplete).to contain_exactly(incomplete)
    end
  end

  describe "#usable?" do
    it "is true for a complete recipe" do
      expect(build(:recipe)).to be_usable
    end

    it "is true for a recipe under review" do
      expect(build(:recipe, :review)).to be_usable
    end

    it "is false for an incomplete recipe" do
      expect(build(:recipe, :incomplete)).not_to be_usable
    end
  end

  describe "#status_label" do
    it "translates the status to Portuguese" do
      expect(build(:recipe, :review).status_label).to eq("Em revisão")
    end
  end

  describe "#parent_products" do
    it "lists the products whose composition uses this recipe" do
      recipe = create(:recipe, yield_unit: "porcao")
      product = create(:product)
      create(:product_component, :for_recipe, product: product, component: recipe)

      expect(recipe.parent_products).to contain_exactly(product)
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

  describe "#ancestor_recipe_ids" do
    it "is empty for a recipe nothing uses" do
      expect(create(:recipe).ancestor_recipe_ids).to be_empty
    end

    it "walks the whole chain upwards" do
      leaf = create(:recipe, yield_unit: "porcao")
      middle = create(:recipe, yield_unit: "porcao")
      top = create(:recipe, yield_unit: "porcao")
      create(:recipe_item, :for_recipe, recipe: middle, component: leaf)
      create(:recipe_item, :for_recipe, recipe: top, component: middle)

      expect(leaf.ancestor_recipe_ids).to contain_exactly(middle.id, top.id)
    end

    it "terminates against data that is already cyclic" do
      first = create(:recipe, yield_unit: "porcao")
      second = create(:recipe, yield_unit: "porcao")
      create(:recipe_item, :for_recipe, recipe: first, component: second)
      # Written straight to the table, as in the descendant walk above: the
      # validation that normally prevents this is what relies on termination.
      described_class.connection.execute(<<~SQL.squish)
        INSERT INTO recipe_items (recipe_id, component_type, component_id, quantity, unit,
                                  measured_cooked, position, created_at, updated_at)
        VALUES (#{second.id}, 'Recipe', #{first.id}, 1, 'porcao', false, 0, NOW(), NOW())
      SQL

      ids = Timeout.timeout(5) { first.ancestor_recipe_ids }

      expect(ids).to contain_exactly(first.id, second.id)
    end
  end

  describe "#affected_product_ids" do
    it "includes a product composed directly of the recipe" do
      recipe = create(:recipe, yield_unit: "porcao")
      product = create(:product)
      create(:product_component, :for_recipe, product: product, component: recipe)

      expect(recipe.affected_product_ids).to contain_exactly(product.id)
    end

    it "includes a product reached through a sub-recipe" do
      leaf = create(:recipe, yield_unit: "porcao")
      top = create(:recipe, yield_unit: "porcao")
      create(:recipe_item, :for_recipe, recipe: top, component: leaf)
      product = create(:product)
      create(:product_component, :for_recipe, product: product, component: top)

      expect(leaf.affected_product_ids).to contain_exactly(product.id)
    end

    it "lists a product reached by two paths only once" do
      leaf = create(:recipe, yield_unit: "porcao")
      top = create(:recipe, yield_unit: "porcao")
      create(:recipe_item, :for_recipe, recipe: top, component: leaf)
      product = create(:product)
      create(:product_component, :for_recipe, product: product, component: leaf)
      create(:product_component, :for_recipe, product: product, component: top)

      expect(leaf.affected_product_ids).to contain_exactly(product.id)
    end

    it "is empty when the recipe feeds no product at all" do
      leaf = create(:recipe, yield_unit: "porcao")
      create(:recipe_item, :for_recipe, recipe: create(:recipe, yield_unit: "porcao"), component: leaf)

      expect(leaf.affected_product_ids).to be_empty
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
