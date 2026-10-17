require "rails_helper"

RSpec.describe MeasurementUnit do
  describe ".fetch" do
    it "returns the unit for a known code" do
      expect(described_class.fetch("kg").dimension).to eq(:mass)
    end

    it "raises for an unknown code" do
      expect { described_class.fetch("arroba") }.to raise_error(described_class::UnknownUnitError)
    end
  end

  describe ".name_for" do
    it "reads a unit the way it is written next to a number" do
      expect(described_class.name_for("porcao")).to eq("porção")
      expect(described_class.name_for("porcao", BigDecimal("1.5"))).to eq("porção")
      expect(described_class.name_for("porcao", 2)).to eq("porções")
      expect(described_class.name_for("pacote", 3)).to eq("pacotes")
      expect(described_class.name_for("kg", 5)).to eq("kg")
    end

    it "keeps a code outside the registry as it is" do
      expect(described_class.name_for("bandeja", 2)).to eq("bandeja")
    end
  end

  describe ".readable" do
    it "turns a thousand grams or more into kg, and ml into l" do
      expect(described_class.readable(4036, "g")).to eq([ BigDecimal("4.036"), "kg" ])
      expect(described_class.readable(1000, "ml")).to eq([ BigDecimal(1), "l" ])
    end

    it "turns less than a kg into grams, and less than a litre into ml" do
      expect(described_class.readable("0.25", "kg")).to eq([ BigDecimal(250), "g" ])
      expect(described_class.readable("0.56", "l")).to eq([ BigDecimal(560), "ml" ])
      expect(described_class.readable(999, "g")).to eq([ BigDecimal(999), "g" ])
    end

    it "leaves other units as they are" do
      expect(described_class.readable(2500, "unidade")).to eq([ BigDecimal(2500), "unidade" ])
    end
  end

  describe ".compatible?" do
    it "is true inside the same dimension" do
      expect(described_class.compatible?("kg", "g")).to be(true)
      expect(described_class.compatible?("l", "ml")).to be(true)
    end

    it "is false across dimensions" do
      expect(described_class.compatible?("kg", "l")).to be(false)
    end

    it "is false between two discrete units" do
      expect(described_class.compatible?("caixa", "unidade")).to be(false)
      expect(described_class.compatible?("pacote", "lata")).to be(false)
    end

    it "is false for an unknown code" do
      expect(described_class.compatible?("kg", "arroba")).to be(false)
    end
  end

  describe ".convert" do
    it "converts within mass" do
      expect(described_class.convert(1, from: "kg", to: "g")).to eq(BigDecimal("1000"))
      expect(described_class.convert(500, from: "g", to: "kg")).to eq(BigDecimal("0.5"))
    end

    it "converts within volume" do
      expect(described_class.convert(12, from: "l", to: "ml")).to eq(BigDecimal("12000"))
      expect(described_class.convert(250, from: "ml", to: "l")).to eq(BigDecimal("0.25"))
    end

    it "round-trips exactly" do
      litres = described_class.convert(250, from: "ml", to: "l")
      expect(described_class.convert(litres, from: "l", to: "ml")).to eq(BigDecimal("250"))
    end

    it "returns a BigDecimal, never a Float" do
      expect(described_class.convert(1.5, from: "kg", to: "g")).to be_a(BigDecimal)
    end

    it "is a no-op between identical units" do
      expect(described_class.convert(BigDecimal("3.75"), from: "kg", to: "kg")).to eq(BigDecimal("3.75"))
    end

    it "raises across dimensions" do
      expect { described_class.convert(1, from: "kg", to: "l") }
        .to raise_error(described_class::IncompatibleUnitsError)
    end

    it "raises between two discrete units" do
      expect { described_class.convert(1, from: "caixa", to: "unidade") }
        .to raise_error(described_class::IncompatibleUnitsError)
    end
  end

  describe ".options_compatible_with" do
    it "offers only units of the same dimension" do
      expect(described_class.options_compatible_with("kg").map(&:last)).to contain_exactly("kg", "g")
    end

    it "offers only itself for a discrete unit" do
      expect(described_class.options_compatible_with("caixa").map(&:last)).to contain_exactly("caixa")
    end
  end
end
