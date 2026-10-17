require "rails_helper"

RSpec.describe "Admin::RecipeSimulations" do
  before { sign_in create(:admin_user) }

  let(:recipe) { create(:recipe, name: "Massa", yield_quantity: 2, yield_unit: "kg") }
  let!(:item) { create(:recipe_item, recipe: recipe, component: create(:ingredient, name: "Farinha"), quantity: 1, unit: "kg") }

  it "is offered on the recipe screen" do
    get admin_recipe_path(recipe)

    expect(Nokogiri::HTML(response.body).at_css("a[href='#{admin_recipe_simulation_path(recipe)}']").text).to eq("Simular medida")
  end

  it "starts with the form filled in with the current yield, offering only units of the same kind" do
    get admin_recipe_simulation_path(recipe)

    page = Nokogiri::HTML(response.body)
    expect(page.at_css("input#quantity")["value"]).to eq("2")
    expect(page.css("select#unit option").map { |option| option["value"] }).to eq(%w[kg g])
    expect(page.at_css("table")).to be_nil
  end

  it "shows every line at the measure asked for, without saving anything" do
    expect {
      get admin_recipe_simulation_path(recipe, quantity: "500", unit: "g")
    }.not_to change { [ recipe.reload.updated_at, item.reload.quantity, RecipeItem.count ] }

    expect(response).to have_http_status(:success)
    row = Nokogiri::HTML(response.body).css("table").first.css("tbody tr").first.css("td").map { |cell| cell.text.squish }
    expect(row[0..2]).to eq([ "Farinha", "1 kg", "0,25 kg" ])
    expect(response.body).to include("nada aqui é salvo")
  end

  it "links a sub-recipe to its own simulation at the amount needed" do
    filling = create(:recipe, yield_quantity: 1, yield_unit: "kg")
    create(:recipe_item, recipe: recipe, component: filling, quantity: 1, unit: "kg")

    get admin_recipe_simulation_path(recipe, quantity: "4", unit: "kg")

    expect(Nokogiri::HTML(response.body).at_css("a[href='#{admin_recipe_simulation_path(filling, quantity: "2", unit: "kg")}']")).to be_present
  end

  it "explains a measure of another kind" do
    get admin_recipe_simulation_path(recipe, quantity: "1", unit: "l")

    expect(Nokogiri::HTML(response.body).at_css("[role=alert]").text).to include("Massa rende em kg: informe em kg ou g.")
  end
end
