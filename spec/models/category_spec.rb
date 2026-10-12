require "rails_helper"

RSpec.describe Category do
  describe "associations" do
    it { is_expected.to have_many(:products).dependent(:destroy) }
  end

  describe "validations" do
    subject { build(:category, slug: "fixed-slug") }

    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_uniqueness_of(:slug) }
    it { is_expected.to validate_uniqueness_of(:name).case_insensitive }

    it "rejects a slug with invalid characters" do
      category = build(:category, name: "Bolos", slug: "Bolos Especiais!")
      expect(category).not_to be_valid
      expect(category.errors[:slug]).to be_present
    end

    it "rejects a negative position" do
      expect(build(:category, position: -1)).not_to be_valid
    end
  end

  describe "factory" do
    it "builds a valid category" do
      expect(build(:category)).to be_valid
    end
  end

  describe "slug generation" do
    it "auto-generates a slug from the name when blank" do
      category = create(:category, name: "Bolos de Aniversário", slug: nil)
      expect(category.slug).to eq("bolos-de-anivers-rio")
    end

    it "keeps an explicitly provided slug" do
      category = create(:category, name: "Bolos", slug: "custom-slug")
      expect(category.slug).to eq("custom-slug")
    end
  end

  describe ".ordered" do
    it "orders by position then name" do
      b = create(:category, name: "B", position: 0)
      a = create(:category, name: "A", position: 0)
      c = create(:category, name: "C", position: 1)

      expect(Category.ordered).to eq([ a, b, c ])
    end
  end

  describe "#to_param" do
    it "returns the slug" do
      category = build(:category, slug: "doces")
      expect(category.to_param).to eq("doces")
    end
  end
end
