require "rails_helper"

RSpec.describe "Admin::ProductSimulations" do
  before { sign_in create(:admin_user) }

  let(:product) { create(:product) }
  let!(:component) { create(:product_component, product: product, component: create(:ingredient, name: "Farinha"), quantity: 2, unit: "kg") }

  it "is offered on the product screen" do
    get admin_product_path(product)

    expect(Nokogiri::HTML(response.body).at_css("a[href='#{admin_product_simulation_path(product)}']").text).to eq("Simular medida")
  end

  it "scales the composition from its weight, without saving anything" do
    expect {
      get admin_product_simulation_path(product, quantity: "1", unit: "kg")
    }.not_to change { [ product.reload.updated_at, component.reload.quantity ] }

    page = Nokogiri::HTML(response.body)
    expect(page.css("select#unit option").map { |option| option["value"] }).to eq(%w[kg g])
    row = page.css("table").first.css("tbody tr").first.css("td").map { |cell| cell.text.squish }
    expect(row[0..2]).to eq([ "Farinha", "2 kg", "1 kg" ])
  end

  it "opens on the weight the composition adds up to" do
    get admin_product_simulation_path(product)

    page = Nokogiri::HTML(response.body)
    expect(page.at_css("input#quantity")["value"]).to eq("2")
    expect(page.at_css("select#unit option[selected]")["value"]).to eq("kg")
    row = page.css("table").first.css("tbody tr").first.css("td").map { |cell| cell.text.squish }
    expect(row[0..2]).to eq([ "Farinha", "2 kg", "2 kg" ])
  end

  it "shows what a line counted in units weighs, as registered and simulated" do
    sponge = create(:recipe, name: "Pão de Ló", yield_quantity: 1, yield_unit: "unidade")
    create(:recipe_item, recipe: sponge, component: create(:ingredient, name: "Ovos e farinha"), quantity: 500, unit: "g")
    create(:product_component, product: product, component: sponge, quantity: 1, unit: "unidade")

    get admin_product_simulation_path(product, quantity: "1250", unit: "g")

    rows = Nokogiri::HTML(response.body).css("table").first.css("tbody tr").map { |tr| tr.css("td").map { |cell| cell.text.squish } }
    expect(rows[0][1..2]).to eq([ "2 kg", "1 kg" ])
    expect(rows[1][1]).to eq("1 unidade ≈ 500 g")
    expect(rows[1][2]).to start_with("0,5 unidade ≈ 250 g")
  end

  it "shows a simulated measure of a thousand grams or more in kg, to three decimals" do
    get admin_product_simulation_path(product, quantity: "4036", unit: "g")

    expect(Nokogiri::HTML(response.body).text.squish).to include("Medida simulada 4,036 kg")
  end

  it "offers litres for a mostly liquid composition" do
    component.update!(component: create(:ingredient, :liquid), unit: "l")

    get admin_product_simulation_path(product)

    page = Nokogiri::HTML(response.body)
    expect(page.css("select#unit option").map { |option| option["value"] }).to eq(%w[l ml])
    expect(page.at_css("select#unit option[selected]")["value"]).to eq("l")
  end

  it "asks for the headcount when a component is per person" do
    component.update!(basis: "per_person", quantity: "0.1")

    get admin_product_simulation_path(product, quantity: "1", unit: "kg")

    page = Nokogiri::HTML(response.body)
    expect(page.at_css("input#people_count[required]")).to be_present
    expect(page.at_css("[role=alert]").text).to include("informe a quantidade de pessoas")
  end
end
