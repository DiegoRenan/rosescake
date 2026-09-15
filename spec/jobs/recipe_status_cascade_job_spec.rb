require "rails_helper"

RSpec.describe RecipeStatusCascadeJob do
  def compose(product, recipe)
    create(:product_component, :for_recipe, product: product, component: recipe)
  end

  def nest(parent, child)
    create(:recipe_item, :for_recipe, recipe: parent, component: child)
  end

  it "moves a product composed directly of the recipe to review" do
    recipe = create(:recipe, yield_unit: "porcao")
    product = create(:product)
    compose(product, recipe)

    described_class.perform_now(recipe.id)

    expect(product.reload).to be_review
  end

  it "reaches a product through a chain of sub-recipes" do
    leaf = create(:recipe, yield_unit: "porcao")
    middle = create(:recipe, yield_unit: "porcao")
    top = create(:recipe, yield_unit: "porcao")
    nest(middle, leaf)
    nest(top, middle)
    product = create(:product)
    compose(product, top)

    described_class.perform_now(leaf.id)

    expect(product.reload).to be_review
  end

  it "leaves a product that was already incomplete alone" do
    recipe = create(:recipe, yield_unit: "porcao")
    product = create(:product, :incomplete)
    compose(product, recipe)

    described_class.perform_now(recipe.id)

    expect(product.reload).to be_incomplete
  end

  it "does not touch products that do not use the recipe" do
    recipe = create(:recipe, yield_unit: "porcao")
    compose(create(:product), recipe)
    bystander = create(:product)

    described_class.perform_now(recipe.id)

    expect(bystander.reload).to be_complete
  end

  it "can run twice without further effect" do
    recipe = create(:recipe, yield_unit: "porcao")
    product = create(:product)
    compose(product, recipe)

    described_class.perform_now(recipe.id)
    expect { described_class.perform_now(recipe.id) }.not_to change { product.reload.status }
  end

  it "does nothing when the recipe is gone" do
    expect { described_class.perform_now(0) }.not_to raise_error
  end

  it "leaves the product visible in the shop" do
    recipe = create(:recipe, yield_unit: "porcao")
    product = create(:product, active: true)
    compose(product, recipe)

    described_class.perform_now(recipe.id)

    # Status is costing maturity, not shop visibility.
    expect(product.reload).to be_active
  end
end
