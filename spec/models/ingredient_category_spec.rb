require "rails_helper"

RSpec.describe IngredientCategory do
  subject { build(:ingredient_category) }

  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_uniqueness_of(:name).case_insensitive }

  it "squishes the name" do
    expect(create(:ingredient_category, name: "  Massas   secas ").name).to eq("Massas secas")
  end

  it "is not destroyed while ingredients use it" do
    category = create(:ingredient_category)
    create(:ingredient, category: category)

    expect(category.destroy).to be(false)
    expect(category.errors).to be_present
  end

  it "is destroyed when no ingredient uses it" do
    category = create(:ingredient_category)

    expect { category.destroy }.to change(described_class, :count).by(-1)
  end
end
