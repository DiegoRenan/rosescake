require "rails_helper"

RSpec.describe KitchenMeasure do
  describe ".fetch" do
    it "returns the measure for a known code" do
      expect(described_class.fetch("colher_sopa").label).to eq("Colher de sopa")
    end

    it "raises for an unknown code" do
      expect { described_class.fetch("concha") }.to raise_error(MeasurementUnit::UnknownUnitError)
    end
  end

  it "never shares a code with a standard unit" do
    expect(described_class::CODES & MeasurementUnit::CODES).to be_empty
  end

  it "only converts to mass or volume" do
    expect(described_class::TARGET_UNITS.map { |code| MeasurementUnit.fetch(code).dimension }.uniq)
      .to contain_exactly(:mass, :volume)
    expect(described_class::ALL.map(&:default_unit)).to all(be_in(described_class::TARGET_UNITS))
  end

  describe ".convertible_to?" do
    it "is true only for mass and volume" do
      expect(described_class.convertible_to?("kg")).to be(true)
      expect(described_class.convertible_to?("l")).to be(true)
      expect(described_class.convertible_to?("unidade")).to be(false)
      expect(described_class.convertible_to?("porcao")).to be(false)
    end
  end
end
