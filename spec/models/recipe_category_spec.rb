require "rails_helper"

RSpec.describe RecipeCategory do
  subject { build(:recipe_category) }

  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_uniqueness_of(:name).case_insensitive }

  it "squishes the name" do
    expect(create(:recipe_category, name: "  Massas   secas ").name).to eq("Massas secas")
  end

  it "is not destroyed while recipes use it" do
    category = create(:recipe_category)
    create(:recipe, category: category)

    expect(category.destroy).to be(false)
    expect(category.errors).to be_present
  end

  it "is destroyed when no recipe uses it" do
    category = create(:recipe_category)

    expect { category.destroy }.to change(described_class, :count).by(-1)
  end
end
