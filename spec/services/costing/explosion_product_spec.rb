require "rails_helper"

RSpec.describe Costing::Explosion, ".for_product" do
  # Picanha at R$ 60,00/kg, no waste.
  let(:meat) do
    create(:ingredient, name: "Picanha", base_unit: "kg").tap do |ingredient|
      create(:purchase, ingredient: ingredient, quantity: 12, unit: "kg", amount_paid: "720.00")
    end
  end

  it "multiplies a per_person component by the headcount" do
    product = create(:product)
    create(:product_component, :per_person, product: product, component: meat,
                                            quantity: 300, unit: "g")

    line = described_class.for_product(product, people_count: 50).first

    expect(line.gross_quantity).to eq(BigDecimal("15"))
    expect(line.cost).to eq(BigDecimal("900.00"))
  end

  it "ignores the headcount for a fixed component" do
    charcoal = create(:ingredient, base_unit: "pacote")
    create(:purchase, ingredient: charcoal, quantity: 1, unit: "pacote", amount_paid: "25.00")
    product = create(:product)
    create(:product_component, product: product, component: charcoal,
                               quantity: 1, unit: "pacote", basis: "fixed")

    line = described_class.for_product(product, people_count: 50).first

    expect(line.gross_quantity).to eq(BigDecimal("1"))
    expect(line.cost).to eq(BigDecimal("25.00"))
  end

  it "scales a fixed component by how many of the product were ordered" do
    charcoal = create(:ingredient, base_unit: "pacote")
    create(:purchase, ingredient: charcoal, quantity: 1, unit: "pacote", amount_paid: "25.00")
    product = create(:product)
    create(:product_component, product: product, component: charcoal,
                               quantity: 1, unit: "pacote", basis: "fixed")

    line = described_class.for_product(product, product_quantity: 3).first

    expect(line.gross_quantity).to eq(BigDecimal("3"))
  end

  it "multiplies a per_person component by both headcount and product quantity" do
    product = create(:product)
    create(:product_component, :per_person, product: product, component: meat,
                                            quantity: 300, unit: "g")

    line = described_class.for_product(product, product_quantity: 2, people_count: 50).first

    expect(line.gross_quantity).to eq(BigDecimal("30"))
  end

  it "raises when a per_person component meets a missing headcount" do
    product = create(:product)
    create(:product_component, :per_person, product: product, component: meat, quantity: 300, unit: "g")

    expect { described_class.for_product(product, people_count: nil) }
      .to raise_error(Costing::MissingPeopleCountError)
  end

  it "explodes a recipe component through to its ingredients" do
    recipe = create(:recipe, name: "Carne Assada", yield_quantity: 10, yield_unit: "porcao")
    create(:recipe_item, recipe: recipe, component: meat, quantity: 3, unit: "kg")
    product = create(:product, name: "Buffet Churrasco")
    create(:product_component, :per_person, product: product, component: recipe,
                                            quantity: 1, unit: "porcao")

    line = described_class.for_product(product, people_count: 50).first

    # 50 portions is 5 batches, so 15 kg of meat.
    expect(line.gross_quantity).to eq(BigDecimal("15"))
    expect(line.path).to eq([ "Buffet Churrasco", "Carne Assada" ])
  end

  it "returns no lines for a product with no composition" do
    expect(described_class.for_product(create(:product), people_count: 10)).to be_empty
  end
end
