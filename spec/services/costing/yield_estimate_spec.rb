require "rails_helper"

RSpec.describe Costing::YieldEstimate do
  def line(name, quantity, base_unit, id: name.hash)
    Costing::Explosion::IngredientLine.new(
      ingredient_id: id, ingredient_name: name, base_unit: base_unit,
      net_quantity: BigDecimal(quantity.to_s), gross_quantity: BigDecimal(quantity.to_s),
      unit_cost: nil, cost: BigDecimal(0), path: []
    )
  end

  it "adds up solids in grams" do
    estimate = described_class.new([ line("Farinha", "0.5", "kg"), line("Açúcar", "0.25", "kg") ])

    expect(estimate.total).to eq(BigDecimal("750"))
    expect(estimate.unit).to eq("g")
    expect(estimate).not_to be_liquid
  end

  # 1 ml counts as 1 g: close enough for milk, cream and syrups, and the only
  # way to add a recipe that mixes both.
  it "adds liquids to solids at 1 ml ≈ 1 g" do
    estimate = described_class.new([ line("Leite", "0.5", "l"), line("Chocolate em Pó", "0.03", "kg") ])

    expect(estimate.total).to eq(BigDecimal("530"))
  end

  it "reads as liquid when the volume outweighs the solids" do
    estimate = described_class.new([ line("Leite", "0.5", "l"), line("Chocolate em Pó", "0.03", "kg") ])

    expect(estimate).to be_liquid
    expect(estimate.unit).to eq("ml")
  end

  it "reads as solid on a tie" do
    estimate = described_class.new([ line("Leite", "0.1", "l"), line("Farinha", "0.1", "kg") ])

    expect(estimate).not_to be_liquid
  end

  it "leaves out ingredients counted in units, listing them once each" do
    estimate = described_class.new([
      line("Farinha", "0.5", "kg"),
      line("Ovo", "2", "unidade", id: 7),
      line("Ovo", "1", "unidade", id: 7)
    ])

    expect(estimate.total).to eq(BigDecimal("500"))
    expect(estimate.uncounted).to eq([ { name: "Ovo", quantity: BigDecimal("3"), unit: "unidade" } ])
  end

  it "is empty when nothing has a weight or volume" do
    expect(described_class.new([ line("Ovo", "2", "unidade") ])).to be_empty
    expect(described_class.new([])).to be_empty
  end
end
