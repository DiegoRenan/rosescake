require "rails_helper"

RSpec.describe Recipe do
  def recipe_category(name)
    RecipeCategory.find_or_create_by!(name: name)
  end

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

  describe "changing yield_unit" do
    it "is allowed within the same dimension" do
      recipe = create(:recipe, yield_quantity: 1, yield_unit: "l")
      create(:recipe_item, component: recipe, quantity: 500, unit: "ml")

      recipe.yield_unit = "ml"
      expect(recipe).to be_valid
    end

    it "is rejected when a parent recipe line would become unconvertible" do
      recipe = create(:recipe, yield_quantity: 500, yield_unit: "ml")
      parent = create(:recipe, name: "Recheio de Prestígio")
      create(:recipe_item, recipe: parent, component: recipe, quantity: 500, unit: "ml")

      recipe.yield_unit = "unidade"
      expect(recipe).not_to be_valid
      expect(recipe.errors[:yield_unit].join).to include("não pode mudar", "Recheio de Prestígio")
    end

    it "is rejected when a product component would become unconvertible" do
      recipe = create(:recipe, yield_quantity: 500, yield_unit: "ml")
      product = create(:product)
      create(:product_component, product: product, component: recipe, quantity: 200, unit: "ml")

      recipe.yield_unit = "unidade"
      expect(recipe).not_to be_valid
      expect(recipe.errors[:yield_unit].join).to include(product.name)
    end

    it "is allowed on a recipe nothing else uses" do
      recipe = create(:recipe, yield_unit: "ml")
      recipe.yield_unit = "unidade"
      expect(recipe).to be_valid
    end
  end

  describe "status" do
    it "starts incomplete, since nothing backs its cost yet" do
      expect(described_class.new).to be_incomplete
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

    # O índice explode a receita uma vez e passa o total adiante, para não
    # explodir a mesma receita duas vezes por card.
    it "derives the unit cost from a total it is handed" do
      recipe = create(:recipe, yield_quantity: 10, yield_unit: "porcao")

      expect(recipe.cost_per_yield(total: BigDecimal("6.40"))).to eq(BigDecimal("0.64"))
    end
  end

  describe "image" do
    it "accepts a PNG" do
      recipe = create(:recipe)
      recipe.image.attach(banner_file)

      expect(recipe).to be_valid
    end

    it "rejects a format that is not PNG, JPG or WEBP" do
      recipe = create(:recipe)
      recipe.image.attach(banner_file(fixture: "banner.gif", type: "image/gif"))

      expect(recipe).not_to be_valid
      expect(recipe.errors[:image]).to be_present
    end
  end

  describe "search" do
    let(:search_key) { :name_unaccented_or_category_unaccented_i_cont }

    it "matches a name regardless of accents" do
      recipe = create(:recipe, name: "Pão de Ló Branco")

      expect(Recipe.ransack(search_key => "pao de lo").result).to include(recipe)
    end

    # O inverso do caso acima: o termo digitado também é normalizado, senão
    # buscar *com* acento deixaria de casar com a coluna sem acento.
    it "matches an accented term" do
      recipe = create(:recipe, name: "Bolo de Fuba")

      expect(Recipe.ransack(search_key => "Fubá").result).to include(recipe)
    end

    it "matches the category" do
      recipe = create(:recipe, name: "Creme Qualquer", category: recipe_category("Recheio"))
      other = create(:recipe, name: "Massa Qualquer", category: recipe_category("Massa Base"))

      result = Recipe.ransack(search_key => "recheio").result

      expect(result).to include(recipe)
      expect(result).not_to include(other)
    end

    it "treats SQL wildcards as literal characters" do
      create(:recipe, name: "Bolo Simples")

      expect(Recipe.ransack(search_key => "%").result).to be_empty
    end
  end

  describe ".filtered_by_category" do
    it "returns every recipe for a blank category" do
      recipe = create(:recipe, category: recipe_category("Recheio"))

      expect(Recipe.filtered_by_category(nil)).to include(recipe)
    end

    it "groups the ones with no category under the blank sentinel" do
      uncategorized = create(:recipe, category: nil)
      categorized = create(:recipe, category: recipe_category("Recheio"))

      result = Recipe.filtered_by_category(Recipe::BLANK_CATEGORY)

      expect(result).to include(uncategorized)
      expect(result).not_to include(categorized)
    end
  end
end
