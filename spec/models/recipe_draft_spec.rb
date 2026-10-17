require "rails_helper"

RSpec.describe RecipeDraft do
  describe "#initialize" do
    it "is closed without session data" do
      draft = described_class.new(nil)

      expect(draft).not_to be_open
      expect(draft.to_session).to be_nil
    end

    it "rebuilds the picked ingredients from session data" do
      draft = described_class.new({ "ingredient_ids" => [ 3, "5" ] })

      expect(draft).to be_open
      expect(draft.ingredient_ids).to eq([ 3, 5 ])
    end
  end

  describe "#add" do
    it "keeps each ingredient once, in the order picked" do
      sugar, flour = create_list(:ingredient, 2)
      draft = described_class.new

      draft.add(flour)
      draft.add(sugar)
      draft.add(flour)

      expect(draft.ingredients).to eq([ flour, sugar ])
      expect(draft.to_session).to eq({ "ingredient_ids" => [ flour.id, sugar.id ] })
    end
  end

  describe "#ingredients" do
    it "leaves out ingredients deactivated or deleted since they were picked" do
      kept = create(:ingredient)
      inactive = create(:ingredient, active: false)
      draft = described_class.new({ "ingredient_ids" => [ kept.id, inactive.id, 0 ] })

      expect(draft.ingredients).to eq([ kept ])
    end
  end

  describe "#keep" do
    it "drops the ingredients not in the list and keeps the draft's order" do
      draft = described_class.new({ "ingredient_ids" => [ 1, 2, 3 ] })

      draft.keep(%w[3 1])

      expect(draft.ingredient_ids).to eq([ 1, 3 ])
    end
  end

  describe "#discard" do
    it "closes the draft" do
      draft = described_class.new({ "ingredient_ids" => [ 1 ] })

      draft.discard

      expect(draft.to_session).to be_nil
    end
  end
end
