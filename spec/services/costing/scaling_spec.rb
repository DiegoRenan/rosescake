require "rails_helper"

RSpec.describe Costing::Scaling do
  describe ".for_recipe" do
    it "scales every line so the recipe yields the measure asked for" do
      recipe = create(:recipe, yield_quantity: "1.2", yield_unit: "kg")
      flour = create(:recipe_item, recipe: recipe, quantity: "0.6", unit: "kg")
      sugar = create(:recipe_item, recipe: recipe, quantity: 300, unit: "g")

      scaling = described_class.for_recipe(recipe, quantity: "1", unit: "kg")

      expect(scaling.factor).to be_within(BigDecimal("0.0001")).of(BigDecimal(1) / BigDecimal("1.2"))
      expect(scaling.rows.map(&:line)).to eq([ flour, sugar ])
      expect(scaling.rows.map { |row| row.quantity.round(3) }).to eq([ BigDecimal("0.5"), BigDecimal("250") ])
      expect(scaling.rows.map(&:unit)).to eq(%w[kg g])
      expect(scaling.rows.map(&:original)).to eq([ BigDecimal("0.6"), BigDecimal("300") ])
    end

    it "takes litres for a recipe that yields in ml" do
      recipe = create(:recipe, yield_quantity: 500, yield_unit: "ml")
      milk = create(:ingredient, :liquid)
      create(:recipe_item, recipe: recipe, component: milk, quantity: "0.4", unit: "l")

      scaling = described_class.for_recipe(recipe, quantity: "1", unit: "l")

      expect(scaling.factor).to eq(2)
      expect(scaling.rows.first.quantity).to eq(BigDecimal("0.8"))
      expect(scaling.ingredients.first.quantity).to eq(BigDecimal("0.8"))
    end

    it "scales a recipe by portions" do
      recipe = create(:recipe, yield_quantity: 10, yield_unit: "porcao")
      create(:recipe_item, recipe: recipe, quantity: 1, unit: "kg")

      scaling = described_class.for_recipe(recipe, quantity: "25", unit: "porcao")

      expect(scaling.rows.first.quantity).to eq(BigDecimal("2.5"))
    end

    it "reads the quantity as typed in pt-BR" do
      recipe = create(:recipe, yield_quantity: 1, yield_unit: "kg")
      create(:recipe_item, recipe: recipe, quantity: 1, unit: "kg")

      expect(described_class.for_recipe(recipe, quantity: "1,5", unit: "kg").factor).to eq(BigDecimal("1.5"))
      expect(described_class.for_recipe(recipe, quantity: "1/2", unit: "kg").factor).to eq(BigDecimal("0.5"))
    end

    it "scales a recipe yielding in units by what its ingredients weigh" do
      recipe = create(:recipe, yield_quantity: 1, yield_unit: "unidade")
      create(:recipe_item, recipe: recipe, quantity: 400, unit: "g")
      create(:recipe_item, recipe: recipe, component: create(:ingredient, :discrete), quantity: 2, unit: "unidade")

      scaling = described_class.for_recipe(recipe, quantity: "1", unit: "kg")

      expect(scaling.base_quantity).to eq(400)
      expect(scaling.base_unit).to eq("g")
      expect(scaling.rows.map(&:quantity)).to eq([ BigDecimal("1000"), BigDecimal("5") ])
    end

    it "offers g/kg only to a unit yield whose ingredients weigh something" do
      weighed = create(:recipe, yield_unit: "unidade")
      create(:recipe_item, recipe: weighed, quantity: 1, unit: "kg")
      by_weight = create(:recipe, yield_unit: "g")

      expect(described_class.recipe_units(weighed, weighed.yield_estimate).map(&:last)).to eq(%w[unidade kg g])
      expect(described_class.recipe_units(by_weight, by_weight.yield_estimate).map(&:last)).to eq(%w[kg g])
      expect { described_class.for_recipe(create(:recipe, name: "Vazia", yield_unit: "unidade"), quantity: "1", unit: "kg") }
        .to raise_error(described_class::Error, "Vazia rende em unidades: informe em unidades.")
    end

    it "refuses a measure of another kind than the yield" do
      recipe = create(:recipe, name: "Calda", yield_quantity: 500, yield_unit: "ml")

      expect { described_class.for_recipe(recipe, quantity: "1", unit: "kg") }
        .to raise_error(described_class::Error, "Calda rende em ml: informe em l ou ml.")
    end

    it "refuses a blank or non-positive quantity" do
      recipe = create(:recipe)

      %w[abc 0].push("").each do |quantity|
        expect { described_class.for_recipe(recipe, quantity: quantity, unit: "porcao") }
          .to raise_error(described_class::Error, /maior que zero/)
      end
    end

    it "costs the scaled lines the same as the ingredients in total" do
      recipe = create(:recipe, yield_quantity: 1, yield_unit: "kg")
      flour = create(:ingredient)
      create(:purchase, ingredient: flour, quantity: 1, unit: "kg", amount_paid: 10)
      create(:recipe_item, recipe: recipe, component: flour, quantity: 1, unit: "kg")

      scaling = described_class.for_recipe(recipe, quantity: "2", unit: "kg")

      expect(scaling.total_cost).to eq(20)
      expect(scaling.rows.sum(&:cost)).to eq(20)
    end
  end

  describe ".for_product" do
    it "scales the composition from the weight it adds up to" do
      product = create(:product)
      create(:product_component, product: product, quantity: 2, unit: "kg")

      scaling = described_class.for_product(product, quantity: "1", unit: "kg")

      expect(scaling.base_quantity).to eq(BigDecimal("2000"))
      expect(scaling.base_unit).to eq("g")
      expect(scaling.factor).to eq(BigDecimal("0.5"))
      expect(scaling.rows.first.quantity).to eq(BigDecimal("1"))
    end

    it "asks for the headcount when a component is per person" do
      product = create(:product, name: "Buffet")
      create(:product_component, :per_person, product: product, quantity: "0.1", unit: "kg")

      expect { described_class.for_product(product, quantity: "1", unit: "kg") }
        .to raise_error(Costing::MissingPeopleCountError, /Buffet tem itens calculados por pessoa/)

      scaling = described_class.for_product(product, quantity: "10", unit: "kg", people_count: "50")
      expect(scaling.rows.first.original).to eq(BigDecimal("5"))
      expect(scaling.rows.first.quantity).to eq(BigDecimal("10"))
    end

    it "refuses a product whose composition has no weight" do
      product = create(:product)
      create(:product_component, product: product, component: create(:ingredient, :discrete), quantity: 3, unit: "unidade")

      expect { described_class.for_product(product, quantity: "1", unit: "kg") }
        .to raise_error(described_class::Error, /não tem peso para escalar/)
    end
  end
end
