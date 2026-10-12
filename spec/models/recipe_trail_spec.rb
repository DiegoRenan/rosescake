require "rails_helper"

RSpec.describe RecipeTrail do
  it "walks back one step at a time, keeping the rest of the way" do
    product = create(:product)
    recipe = create(:recipe)
    trail = described_class.new.push(product).push(recipe)

    expect(trail.to_params).to eq(trail: "product-#{product.id},recipe-#{recipe.id}")

    back_to, rest = trail.back
    expect(back_to).to eq(recipe)
    expect(rest.to_params).to eq(trail: "product-#{product.id}")
    expect(rest.back.first).to eq(product)
    expect(rest.back.last.to_params).to eq({})
  end

  it "reads its own param back" do
    product = create(:product)

    expect(described_class.parse("product-#{product.id}").back.first).to eq(product)
  end

  it "drops steps it does not recognise" do
    expect(described_class.parse("user-1,../admin,recipe-x").to_params).to eq({})
    expect(described_class.parse(nil)).not_to be_any
  end

  it "ends the walk when the record is gone" do
    expect(described_class.parse("product-0").back).to be_nil
  end

  it "lists every screen on the way, each with the trail it had" do
    product = create(:product)
    recipe = create(:recipe)

    screens = described_class.new.push(product).push(recipe).screens

    expect(screens.map(&:first)).to eq([ product, recipe ])
    expect(screens.map { |_, trail| trail.to_params }).to eq([ {}, { trail: "product-#{product.id}" } ])
    expect(described_class.parse("product-#{product.id},recipe-0").screens).to be_nil
  end

  it "keeps only the latest steps of a long walk" do
    trail = described_class.parse((1..15).map { |id| "recipe-#{id}" }.join(","))

    expect(trail.to_params[:trail].split(",")).to eq((6..15).map { |id| "recipe-#{id}" })
  end
end
