require "rails_helper"

RSpec.describe Costing::PriceBook do
  describe "#unit_cost" do
    it "uses the latest purchase by default" do
      ingredient = create(:ingredient, base_unit: "kg")
      create(:purchase, ingredient: ingredient, quantity: 10, unit: "kg",
                        amount_paid: "100.00", purchased_on: 1.month.ago)
      create(:purchase, ingredient: ingredient, quantity: 10, unit: "kg",
                        amount_paid: "150.00", purchased_on: Date.current)

      expect(described_class.new.unit_cost(ingredient)).to eq(BigDecimal("15"))
    end

    it "averages the last N purchases when configured to" do
      ingredient = create(:ingredient, base_unit: "kg")
      [ [ "100.00", 3 ], [ "150.00", 2 ], [ "200.00", 1 ], [ "900.00", 10 ] ].each do |amount, days_ago|
        create(:purchase, ingredient: ingredient, quantity: 10, unit: "kg",
                          amount_paid: amount, purchased_on: days_ago.days.ago)
      end

      book = described_class.new(costing_method: "average_purchase", average_count: 3)

      # (20 + 15 + 10) / 3 — the R$ 90/kg purchase is outside the sample.
      expect(book.unit_cost(ingredient)).to eq(BigDecimal("15"))
    end

    it "returns nil and records a warning for an ingredient with no purchases" do
      ingredient = create(:ingredient, name: "Sal")
      book = described_class.new

      expect(book.unit_cost(ingredient)).to be_nil
      expect(book.warnings).to contain_exactly(
        hash_including("code" => "missing_purchase", "ingredient" => "Sal")
      )
    end

    it "records the missing-purchase warning only once per ingredient" do
      ingredient = create(:ingredient)
      book = described_class.new
      2.times { book.unit_cost(ingredient) }

      expect(book.warnings.size).to eq(1)
    end

    it "caches so a repeated lookup does not hit the database again" do
      ingredient = create(:ingredient)
      create(:purchase, ingredient: ingredient)
      book = described_class.new
      book.unit_cost(ingredient)

      queries = 0
      subscription = ActiveSupport::Notifications.subscribe("sql.active_record") do |*, payload|
        queries += 1 unless payload[:name].in?([ "SCHEMA", "TRANSACTION" ])
      end
      book.unit_cost(ingredient)
      ActiveSupport::Notifications.unsubscribe(subscription)

      expect(queries).to eq(0)
    end
  end
end
