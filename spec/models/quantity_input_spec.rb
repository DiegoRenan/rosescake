require "rails_helper"

RSpec.describe QuantityInput do
  describe ".parse" do
    {
      "2" => "2",
      "0,5" => "0.5",
      "0.5" => "0.5",
      "1,25" => "1.25",
      " 3 " => "3",
      "1/2" => "0.5",
      "3/4" => "0.75",
      "1 1/2" => "1.5",
      "2 3/4" => "2.75",
      "1 / 2" => "0.5",
      "½" => "0.5",
      "1½" => "1.5",
      "1 ½" => "1.5",
      "1.000" => "1000",
      "1.500,5" => "1500.5",
      "12.000.000" => "12000000"
    }.each do |input, expected|
      it "reads #{input.inspect} as #{expected}" do
        expect(described_class.parse(input)).to eq(BigDecimal(expected))
      end
    end

    it "keeps a third exact until the column rounds it" do
      expect(described_class.parse("1/3")).to be_within(BigDecimal("1e-15")).of(BigDecimal(1) / 3)
    end

    [ "", "   ", "abc", "1/0", "1,2,3", "1..2", "-1", "1/2/3", "2 kg", "1 1" ].each do |input|
      it "does not read #{input.inspect}" do
        expect(described_class.parse(input)).to be_nil
      end
    end
  end

  describe ".format" do
    it "writes the stored value the Brazilian way, without trailing zeros" do
      expect(described_class.format(BigDecimal("0.5000"))).to eq("0,5")
      expect(described_class.format(BigDecimal("1500"))).to eq("1500")
      expect(described_class.format(BigDecimal("0.3333"))).to eq("0,3333")
    end

    it "leaves nil alone" do
      expect(described_class.format(nil)).to be_nil
    end
  end
end
