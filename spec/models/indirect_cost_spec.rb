require "rails_helper"

RSpec.describe IndirectCost do
  describe "validations" do
    subject { build(:indirect_cost) }

    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_uniqueness_of(:name).case_insensitive }
    it { is_expected.to validate_inclusion_of(:kind).in_array(described_class::KINDS) }
    it { is_expected.to validate_numericality_of(:value).is_greater_than_or_equal_to(0) }

    it "caps a percentage kind at 100" do
      expect(build(:indirect_cost, :percentage_of_price, value: 101)).not_to be_valid
      expect(build(:indirect_cost, :percentage_of_price, value: 100)).to be_valid
    end

    it "does not cap a fixed amount" do
      expect(build(:indirect_cost, kind: "per_order", value: 5_000)).to be_valid
    end
  end

  describe "factory" do
    it "builds a valid indirect cost" do
      expect(build(:indirect_cost)).to be_valid
    end
  end

  describe "scopes" do
    it "separates the four kinds" do
      per_order = create(:indirect_cost)
      per_person = create(:indirect_cost, :per_person)
      of_cost = create(:indirect_cost, :percentage_of_cost)
      of_price = create(:indirect_cost, :percentage_of_price)

      expect(described_class.per_order).to contain_exactly(per_order)
      expect(described_class.per_person).to contain_exactly(per_person)
      expect(described_class.percentage_of_cost).to contain_exactly(of_cost)
      expect(described_class.percentage_of_price).to contain_exactly(of_price)
    end

    it ".active returns only active costs" do
      active = create(:indirect_cost, active: true)
      create(:indirect_cost, active: false)
      expect(described_class.active).to contain_exactly(active)
    end
  end

  describe "#percentage?" do
    it "is true only for the percentage kinds" do
      expect(build(:indirect_cost, :percentage_of_cost)).to be_percentage
      expect(build(:indirect_cost, :percentage_of_price)).to be_percentage
      expect(build(:indirect_cost, kind: "per_order")).not_to be_percentage
      expect(build(:indirect_cost, :per_person)).not_to be_percentage
    end
  end
end
