require "rails_helper"

RSpec.describe CostingHelper do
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
