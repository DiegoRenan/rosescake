require "rails_helper"

RSpec.describe Costing::Explosion do
  def priced_ingredient(base_unit: "kg", quantity: 1, amount: "1.00", **attrs)
    ingredient = create(:ingredient, base_unit: base_unit, **attrs)
    create(:purchase, ingredient: ingredient, quantity: quantity, unit: base_unit, amount_paid: amount)
    ingredient
  end

  describe ".for_recipe" do
    it "returns one line per ingredient with the quantity for a single batch" do
      recipe = create(:recipe, yield_quantity: 10, yield_unit: "porcao")
      rice = priced_ingredient(quantity: 5, amount: "32.00")
      create(:recipe_item, recipe: recipe, component: rice, quantity: 1, unit: "kg")

      lines = described_class.for_recipe(recipe)

      expect(lines.size).to eq(1)
      expect(lines.first.gross_quantity).to eq(BigDecimal("1"))
      expect(lines.first.cost).to eq(BigDecimal("6.40"))
    end

    it "converts household measures through the conversion table" do
      recipe = create(:recipe, yield_quantity: 1, yield_unit: "unidade")
      sugar = priced_ingredient(quantity: 1, amount: "5.00")
      milk = priced_ingredient(base_unit: "l", quantity: 1, amount: "4.00")
      create(:measure_conversion, :for_ingredient, ingredient: sugar, measure: "colher_sopa", quantity: 12)
      create(:recipe_item, recipe: recipe, component: sugar, quantity: 2, unit: "colher_sopa")
      create(:recipe_item, recipe: recipe, component: milk, quantity: 1, unit: "xicara")

      lines = described_class.for_recipe(recipe).index_by(&:ingredient_id)

      # 2 × 12 g of sugar; 1 cup of milk by the default 240 ml.
      expect(lines[sugar.id].gross_quantity).to eq(BigDecimal("0.024"))
      expect(lines[sugar.id].cost).to eq(BigDecimal("0.12"))
      expect(lines[milk.id].gross_quantity).to eq(BigDecimal("0.24"))
    end

    it "scales linearly with the number of batches" do
      recipe = create(:recipe, yield_quantity: 10, yield_unit: "porcao")
      rice = priced_ingredient(quantity: 5, amount: "32.00")
      create(:recipe_item, recipe: recipe, component: rice, quantity: 1, unit: "kg")

      # The spec's worked example: 50 people against a recipe yielding 10
      # portions is exactly 5 batches, so 5 kg of rice.
      lines = described_class.for_recipe(recipe, batches: 5)

      expect(lines.first.gross_quantity).to eq(BigDecimal("5"))
      expect(lines.first.cost).to eq(BigDecimal("32.00"))
    end

    it "keeps fractional batches instead of rounding up" do
      recipe = create(:recipe, yield_quantity: 10, yield_unit: "porcao")
      rice = priced_ingredient(quantity: 5, amount: "32.00")
      create(:recipe_item, recipe: recipe, component: rice, quantity: 1, unit: "kg")

      lines = described_class.for_recipe(recipe, batches: BigDecimal("4.7"))

      expect(lines.first.gross_quantity).to eq(BigDecimal("4.7"))
    end
  end

  describe "unit conversion between levels" do
    it "prices a recipe asking for millilitres against a purchase made in litres" do
      milk = create(:ingredient, base_unit: "l")
      create(:purchase, ingredient: milk, quantity: 12, unit: "l", amount_paid: "60.00") # R$ 5,00/l
      recipe = create(:recipe, yield_quantity: 1, yield_unit: "porcao")
      create(:recipe_item, recipe: recipe, component: milk, quantity: 250, unit: "ml")

      line = described_class.for_recipe(recipe).first

      expect(line.gross_quantity).to eq(BigDecimal("0.25"))
      expect(line.cost).to eq(BigDecimal("1.25"))
    end
  end

  describe "waste percentage" do
    it "grosses up the quantity that has to be bought" do
      tomato = priced_ingredient(quantity: 1, amount: "10.00", waste_percentage: 10)
      recipe = create(:recipe, yield_quantity: 1, yield_unit: "porcao")
      create(:recipe_item, recipe: recipe, component: tomato, quantity: 1, unit: "kg")

      line = described_class.for_recipe(recipe).first

      expect(line.net_quantity).to eq(BigDecimal("1"))
      expect(line.gross_quantity).to eq(BigDecimal("1.1111"))
      expect(line.cost).to eq(BigDecimal("11.11"))
    end
  end

  describe "cooking factor" do
    it "walks back to the raw weight when the quantity is written as cooked" do
      meat = priced_ingredient(quantity: 1, amount: "60.00", cooking_factor: 0.75)
      recipe = create(:recipe, yield_quantity: 1, yield_unit: "porcao")
      create(:recipe_item, recipe: recipe, component: meat,
                           quantity: 750, unit: "g", measured_cooked: true)

      line = described_class.for_recipe(recipe).first

      expect(line.gross_quantity).to eq(BigDecimal("1"))
    end

    it "leaves the quantity alone when it is written raw" do
      meat = priced_ingredient(quantity: 1, amount: "60.00", cooking_factor: 0.75)
      recipe = create(:recipe, yield_quantity: 1, yield_unit: "porcao")
      create(:recipe_item, recipe: recipe, component: meat,
                           quantity: 1, unit: "kg", measured_cooked: false)

      line = described_class.for_recipe(recipe).first

      expect(line.gross_quantity).to eq(BigDecimal("1"))
    end

    it "applies the cooking factor before the waste percentage" do
      meat = priced_ingredient(quantity: 1, amount: "60.00", cooking_factor: 0.75, waste_percentage: 20)
      recipe = create(:recipe, yield_quantity: 1, yield_unit: "porcao")
      create(:recipe_item, recipe: recipe, component: meat,
                           quantity: 750, unit: "g", measured_cooked: true)

      line = described_class.for_recipe(recipe).first

      # 750 g cooked -> 1 kg raw -> 1.25 kg to buy
      expect(line.gross_quantity).to eq(BigDecimal("1.25"))
    end
  end

  describe "composed recipes" do
    it "explodes a sub-recipe and records the path" do
      flour = priced_ingredient(quantity: 1, amount: "5.00")
      batter = create(:recipe, name: "Massa", yield_quantity: 2, yield_unit: "porcao")
      create(:recipe_item, recipe: batter, component: flour, quantity: 1, unit: "kg")

      cake = create(:recipe, name: "Bolo", yield_quantity: 1, yield_unit: "porcao")
      create(:recipe_item, :for_recipe, recipe: cake, component: batter, quantity: 1, unit: "porcao")

      line = described_class.for_recipe(cake).first

      # 1 portion of Massa is half a batch, so half the flour.
      expect(line.gross_quantity).to eq(BigDecimal("0.5"))
      expect(line.cost).to eq(BigDecimal("2.50"))
      expect(line.path).to eq([ "Bolo", "Massa" ])
    end

    it "walks three levels deep" do
      sugar = priced_ingredient(quantity: 1, amount: "4.00")
      filling = create(:recipe, yield_quantity: 1, yield_unit: "porcao")
      create(:recipe_item, recipe: filling, component: sugar, quantity: 1, unit: "kg")
      layer = create(:recipe, yield_quantity: 1, yield_unit: "porcao")
      create(:recipe_item, :for_recipe, recipe: layer, component: filling, quantity: 1, unit: "porcao")
      cake = create(:recipe, yield_quantity: 1, yield_unit: "porcao")
      create(:recipe_item, :for_recipe, recipe: cake, component: layer, quantity: 2, unit: "porcao")

      line = described_class.for_recipe(cake).first

      expect(line.gross_quantity).to eq(BigDecimal("2"))
      expect(line.path.size).to eq(3)
    end

    it "raises on data that is already cyclic" do
      first = create(:recipe, yield_quantity: 1, yield_unit: "porcao")
      second = create(:recipe, yield_quantity: 1, yield_unit: "porcao")
      create(:recipe_item, :for_recipe, recipe: first, component: second, quantity: 1, unit: "porcao")
      Recipe.connection.execute(<<~SQL.squish)
        INSERT INTO recipe_items (recipe_id, component_type, component_id, quantity, unit,
                                  measured_cooked, position, created_at, updated_at)
        VALUES (#{second.id}, 'Recipe', #{first.id}, 1, 'porcao', false, 0, NOW(), NOW())
      SQL

      expect { described_class.for_recipe(first) }.to raise_error(Costing::CircularRecipeError)
    end
  end

  describe "an ingredient that was never purchased" do
    it "contributes zero and records a warning" do
      salt = create(:ingredient, name: "Sal", base_unit: "kg")
      recipe = create(:recipe, yield_quantity: 1, yield_unit: "porcao")
      create(:recipe_item, recipe: recipe, component: salt, quantity: 1, unit: "kg")

      book = Costing::PriceBook.new
      line = described_class.for_recipe(recipe, price_book: book).first

      expect(line.unit_cost).to be_nil
      expect(line).not_to be_priced
      expect(line.cost).to eq(BigDecimal("0"))
      expect(book.warnings).to include(hash_including("code" => "missing_purchase"))
    end
  end
end
