require "rails_helper"

RSpec.describe CostingHelper do
  describe "#approximate_amount" do
    it "stays in grams or millilitres under a thousand" do
      expect(helper.approximate_amount(BigDecimal("849.6"), "g")).to eq("≈ 850 g")
      expect(helper.approximate_amount(BigDecimal("530"), "ml")).to eq("≈ 530 ml")
    end

    it "moves to kg or litres from a thousand on" do
      expect(helper.approximate_amount(BigDecimal("1584"), "g")).to eq("≈ 1,58 kg")
      expect(helper.approximate_amount(BigDecimal("2000"), "ml")).to eq("≈ 2 l")
    end
  end

  describe "#component_options" do
    it "tags each item with its own unit and whether household measures apply" do
      flour = create(:ingredient, name: "Farinha", base_unit: "kg")
      eggs = create(:ingredient, name: "Ovos", base_unit: "unidade")
      dough = create(:recipe, name: "Massa", yield_unit: "porcao")

      html = Nokogiri::HTML.fragment(helper.component_options)

      expect(html.at_css("option[value='Ingredient-#{flour.id}']").to_h)
        .to include("data-unit" => "kg", "data-measures" => "true")
      expect(html.at_css("option[value='Ingredient-#{eggs.id}']").to_h)
        .to include("data-unit" => "unidade", "data-measures" => "false")
      expect(html.at_css("option[value='Recipe-#{dough.id}']").to_h)
        .to include("data-unit" => "porcao", "data-measures" => "false")
    end
  end

  describe "#quantity_with_unit" do
    it "writes the unit name, not its code" do
      expect(helper.quantity_with_unit(BigDecimal("12"), "porcao")).to eq("12 porções")
      expect(helper.quantity_with_unit(BigDecimal("1.5"), "kg")).to eq("1,5 kg")
      expect(helper.quantity_with_unit(2, "colher_sopa")).to eq("2 colheres de sopa")
      expect(helper.quantity_with_unit(1, "xicara")).to eq("1 xícara")
      expect(helper.quantity_with_unit(BigDecimal("0.5"), "colher_cha")).to eq("0,5 colher de chá")
    end
  end

  describe "#unit_options" do
    it "tags each unit with its dimension" do
      html = Nokogiri::HTML.fragment(helper.unit_options("ml"))

      expect(html.at_css("option[value='g']")["data-dimension"]).to eq("mass")
      expect(html.at_css("option[value='ml']")["data-dimension"]).to eq("volume")
      expect(html.at_css("option[selected]")["value"]).to eq("ml")
      expect(html.at_css("option[value='xicara']")).to be_nil
    end

    it "adds the household measures when asked" do
      html = Nokogiri::HTML.fragment(helper.unit_options(nil, measures: true))

      expect(html.at_css("optgroup[label='Medidas caseiras'] option[value='xicara']")["data-dimension"])
        .to eq("kitchen")
    end
  end
end
