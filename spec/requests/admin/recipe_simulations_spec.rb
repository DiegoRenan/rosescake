require "rails_helper"

RSpec.describe "Admin::RecipeSimulations" do
  before { sign_in create(:admin_user) }

  let(:recipe) { create(:recipe, name: "Massa", yield_quantity: 2, yield_unit: "kg") }
  let!(:item) { create(:recipe_item, recipe: recipe, component: create(:ingredient, name: "Farinha"), quantity: 1, unit: "kg") }

  it "is offered on the recipe screen" do
    get admin_recipe_path(recipe)

    expect(Nokogiri::HTML(response.body).at_css("a[href='#{admin_recipe_simulation_path(recipe)}']").text).to eq("Simular medida")
  end

  it "opens on the recipe as registered, offering only units of the same kind" do
    get admin_recipe_simulation_path(recipe)

    page = Nokogiri::HTML(response.body)
    expect(page.at_css("input#quantity")["value"]).to eq("2")
    expect(page.css("select#unit option").map { |option| option["value"] }).to eq(%w[kg g])
    row = page.css("table").first.css("tbody tr").first.css("td").map { |cell| cell.text.squish }
    expect(row[0..2]).to eq([ "Farinha", "1 kg", "1 kg" ])
  end

  it "shows the simulated amounts in g under a kg, to three decimals" do
    get admin_recipe_simulation_path(recipe, quantity: "1", unit: "g")

    row = Nokogiri::HTML(response.body).css("table").first.css("tbody tr").first.css("td").map { |cell| cell.text.squish }
    expect(row[2]).to eq("0,5 g")

    get admin_recipe_simulation_path(recipe, quantity: "1/3", unit: "kg")

    row = Nokogiri::HTML(response.body).css("table").first.css("tbody tr").first.css("td").map { |cell| cell.text.squish }
    expect(row[2]).to eq("166,667 g")
  end

  it "shows what a recipe yielding in units weighs, and simulates it in g/kg from there" do
    cake = create(:recipe, name: "Massa Branca", yield_quantity: 1, yield_unit: "unidade")
    create(:recipe_item, recipe: cake, component: create(:ingredient, name: "Açúcar"), quantity: 200, unit: "g")
    create(:recipe_item, recipe: cake, component: create(:ingredient, :discrete, name: "Ovo"), quantity: 3, unit: "unidade")

    get admin_recipe_simulation_path(cake)

    page = Nokogiri::HTML(response.body)
    expect(page.text.squish).to include("Hoje rende 1 unidade (≈ 200 g)", "sem contar Ovo")
    expect(page.at_css("input#quantity")["value"]).to eq("200")
    expect(page.at_css("select#unit option[selected]")["value"]).to eq("g")
    expect(page.css("select#unit option").map { |option| option["value"] }).to eq(%w[unidade kg g])

    get admin_recipe_simulation_path(cake, quantity: "1", unit: "kg")

    rows = Nokogiri::HTML(response.body).css("table").first.css("tbody tr").map { |tr| tr.css("td").map { |cell| cell.text.squish }[0..2] }
    expect(rows).to eq([ [ "Açúcar", "200 g", "1 kg" ], [ "Ovo", "3 unidades", "15 unidades" ] ])
  end

  it "shows every line at the measure asked for, without saving anything" do
    expect {
      get admin_recipe_simulation_path(recipe, quantity: "500", unit: "g")
    }.not_to change { [ recipe.reload.updated_at, item.reload.quantity, RecipeItem.count ] }

    expect(response).to have_http_status(:success)
    row = Nokogiri::HTML(response.body).css("table").first.css("tbody tr").first.css("td").map { |cell| cell.text.squish }
    expect(row[0..2]).to eq([ "Farinha", "1 kg", "250 g" ])
    expect(response.body).to include("nada aqui é salvo")
  end

  it "opens a sub-recipe at the amount needed in a side panel, without leaving the page" do
    filling = create(:recipe, name: "Recheio", yield_quantity: 1, yield_unit: "kg")
    create(:recipe_item, recipe: filling, component: create(:ingredient, name: "Leite Condensado"), quantity: 500, unit: "g")
    create(:recipe_item, recipe: recipe, component: filling, quantity: 1, unit: "kg")

    get admin_recipe_simulation_path(recipe, quantity: "4", unit: "kg")

    page = Nokogiri::HTML(response.body)
    drawer = page.at_css("[data-controller=drawer]")
    expect(drawer.at_css("button[data-action='drawer#open']").text.squish).to eq("ver receita nessa medida")
    panel = drawer.at_css("[role=dialog]")
    expect(panel.at_css("h2").text).to eq("Recheio")
    expect(panel.css("li").map { |li| li.text.squish }).to eq([ "Leite Condensado 1 kg" ])
    expect(panel.at_css("a[href='#{admin_recipe_simulation_path(filling, quantity: "2", unit: "kg")}']").text)
      .to eq("Abrir simulação da receita")
  end

  it "explains a measure of another kind" do
    get admin_recipe_simulation_path(recipe, quantity: "1", unit: "l")

    expect(Nokogiri::HTML(response.body).at_css("[role=alert]").text).to include("Massa rende em kg: informe em kg ou g.")
  end

  describe "coming from a product" do
    let(:product) { create(:product, name: "Bolo de Pote") }
    let(:trail) { "product-#{product.id}" }

    it "keeps the way walked, from the recipe into the simulation and back" do
      get admin_recipe_path(recipe, trail: trail)
      expect(response.body).to include(%(href="#{admin_recipe_simulation_path(recipe, trail: trail)}"))

      get admin_recipe_simulation_path(recipe, trail: trail)

      page = Nokogiri::HTML(response.body)
      crumbs = page.css("nav[aria-label='Você está em'] li").map { |li| [ li.text.squish, li.at_css("a")&.[]("href") ] }
      expect(crumbs).to eq([
        [ "Seção Produtos", admin_products_path ],
        [ "Produto Bolo de Pote", admin_product_path(product) ],
        [ "Receita Massa", admin_recipe_path(recipe, trail: trail) ],
        [ "Você está aqui Simular medida", nil ]
      ])
      expect(page.at_css("form input[type=hidden][name=trail]")["value"]).to eq(trail)
    end

    it "keeps it through the print sheet" do
      get admin_recipe_simulation_path(recipe, quantity: "4", unit: "kg", trail: trail)
      print_path = print_admin_recipe_simulation_path(recipe, quantity: "4", unit: "kg", trail: trail)
      expect(Nokogiri::HTML(response.body).at_css("a[href='#{print_path}']")).to be_present

      get print_path
      back = admin_recipe_simulation_path(recipe, quantity: "4", unit: "kg", trail: trail)
      expect(Nokogiri::HTML(response.body).at_css("a[href='#{back}']")).to be_present
    end
  end

  describe "print sheet" do
    it "is offered on the simulation, at the measure simulated" do
      get admin_recipe_simulation_path(recipe, quantity: "500", unit: "g")

      link = Nokogiri::HTML(response.body).at_css("a[href='#{print_admin_recipe_simulation_path(recipe, quantity: "500", unit: "g")}']")
      expect(link.text.squish).to eq("Imprimir")
    end

    it "lists every amount in a field to edit, sub-recipes opened, without the panel around it" do
      filling = create(:recipe, name: "Recheio", yield_quantity: 1, yield_unit: "kg")
      create(:recipe_item, recipe: filling, component: create(:ingredient, name: "Leite Condensado"), quantity: 500, unit: "g")
      create(:recipe_item, recipe: recipe, component: filling, quantity: 1, unit: "kg")

      expect {
        get print_admin_recipe_simulation_path(recipe, quantity: "4", unit: "kg")
      }.not_to change { [ recipe.reload.updated_at, item.reload.quantity ] }

      expect(response).to have_http_status(:success)
      page = Nokogiri::HTML(response.body)
      expect(page.at_css("aside")).to be_nil
      sheet = page.at_css("[data-controller=print-sheet]")
      expect(sheet.at_css("h1").text).to eq("Massa")
      fields = sheet.css("input[data-print-sheet-target=field]").to_h { |field| [ field["aria-label"], field["value"] ] }
      expect(fields).to include("Medida" => "4 kg", "Quantidade de Farinha" => "2 kg", "Quantidade de Recheio" => "2 kg",
                                "Quantidade de Leite Condensado" => "1 kg", "Total de Farinha" => "2 kg")
      expect(sheet.css("[data-print-sheet-target=output]").size).to eq(sheet.css("[data-print-sheet-target=field]").size)
      expect(sheet.at_css("button[data-action='print-sheet#confirm']").text.squish).to eq("Confirmar e imprimir")
    end

    it "goes back to the simulation when there is nothing to print" do
      get print_admin_recipe_simulation_path(recipe, quantity: "1", unit: "l")

      expect(response).to redirect_to(admin_recipe_simulation_path(recipe, quantity: "1", unit: "l"))
    end
  end
end
