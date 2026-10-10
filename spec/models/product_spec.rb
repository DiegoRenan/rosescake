require "rails_helper"

RSpec.describe Product do
  describe "associations" do
    it { is_expected.to belong_to(:category) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:price) }
    it { is_expected.to validate_presence_of(:unit) }
    it { is_expected.to validate_numericality_of(:price).is_greater_than_or_equal_to(0) }
    it { is_expected.to validate_numericality_of(:min_quantity).only_integer.is_greater_than(0) }
  end

  describe "factory" do
    it "builds a valid product" do
      expect(build(:product)).to be_valid
    end
  end

  describe "scopes" do
    it ".active returns only active products" do
      active = create(:product, active: true)
      create(:product, active: false)

      expect(Product.active).to contain_exactly(active)
    end

    it ".review returns only products under review" do
      review = create(:product, :review)
      create(:product)

      expect(Product.review).to contain_exactly(review)
    end
  end

  describe "#display_unit" do
    it "prices per unit and names the minimum when there is one" do
      expect(build(:product, unit: "unidade", min_quantity: 25).display_unit).to eq("por unidade · mínimo 25")
    end

    it "leaves the minimum out when it is a single unit" do
      expect(build(:product, unit: "bolo", min_quantity: 1).display_unit).to eq("por bolo")
    end
  end

  describe "status" do
    it "defaults to complete" do
      expect(described_class.new).to be_complete
    end

    it "rejects a status outside the enum" do
      product = build(:product)
      product.status = "bogus"

      expect(product).not_to be_valid
      expect(product.errors[:status]).to be_present
    end

    it "is independent of the active flag" do
      product = create(:product, :review, active: true)

      expect(product).to be_review
      expect(product).to be_active
    end

    it "translates the status to Portuguese" do
      expect(build(:product, :review).status_label).to eq("Em revisão")
    end
  end
end
