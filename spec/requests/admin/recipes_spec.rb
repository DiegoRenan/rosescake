require "rails_helper"

RSpec.describe "Admin::Recipes" do
  before { sign_in create(:admin_user) }

  def recipe_category(name)
    RecipeCategory.find_or_create_by!(name: name)
  end

  describe "GET /admin/recipes" do
    it "lists recipes with their cost" do
      recipe = create(:recipe, name: "Arroz Branco", yield_quantity: 10, yield_unit: "porcao")
      rice = create(:ingredient, base_unit: "kg")
      create(:purchase, ingredient: rice, quantity: 5, unit: "kg", amount_paid: "32.00")
      create(:recipe_item, recipe: recipe, component: rice, quantity: 1, unit: "kg")

      get admin_recipes_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Arroz Branco")
      expect(response.body).to include("R$ 6,40")
    end

    it "flags a card whose yield is far from the ingredients" do
      recipe = create(:recipe, yield_quantity: 1, yield_unit: "g")
      create(:recipe_item, recipe: recipe, component: create(:ingredient, base_unit: "kg"), quantity: 633, unit: "g")

      get admin_recipes_path

      expect(response.body).to include("Rendimento longe do peso dos ingredientes")
    end

    it "shows each recipe's approximate weight next to its yield" do
      recipe = create(:recipe, yield_quantity: 10, yield_unit: "porcao")
      create(:recipe_item, recipe: recipe, component: create(:ingredient, base_unit: "kg"), quantity: 750, unit: "g")

      get admin_recipes_path

      expect(response.body).to include("≈ 750 g")
    end
  end

  describe "GET /admin/recipes/:id composition" do
    let(:cream) do
      create(:recipe, name: "Creme de Ninho", yield_quantity: 1, yield_unit: "unidade").tap do |recipe|
        create(:recipe_item, recipe: recipe, component: create(:ingredient, name: "Leite Ninho"), quantity: 200, unit: "g")
      end
    end
    let(:cake) { create(:recipe, name: "Bolo de Ninho") }

    it "opens a sub-recipe's items in a side panel, with the way into it" do
      item = create(:recipe_item, recipe: cake, component: cream, quantity: 2, unit: "unidade")

      get admin_recipe_path(cake)

      title_id = ActionView::RecordIdentifier.dom_id(item, :recipe_drawer_title)
      drawer = Nokogiri::HTML(response.body).at_css("[role=dialog][aria-labelledby=#{title_id}]")
      expect(drawer["class"]).to include("hidden")
      expect(drawer.text.squish).to include("rende 1 unidade", "Nesta receita: 2 unidades", "Leite Ninho", "200 g")
      expect(drawer.at_css("a")["href"]).to eq(admin_recipe_path(cream, trail: "recipe-#{cake.id}"))
    end

    it "shows what each item weighs, a dash when nothing in it is weighed" do
      create(:recipe_item, recipe: cake, component: cream, quantity: 2, unit: "unidade")
      create(:recipe_item, recipe: cake, component: create(:ingredient, :discrete, name: "Ovo"), quantity: 3, unit: "unidade")

      get admin_recipe_path(cake)

      page = Nokogiri::HTML(response.body)
      expect(page.css("thead th").map { |th| th.text.squish }).to include("Peso aprox.")
      weights = page.css("tbody tr").map { |tr| tr.css("td")[2].text.squish }
      expect(weights).to eq([ "Peso aprox. ≈ 400 g", "Peso aprox. —" ])
    end

    it "gives the quantity being edited its own ids, apart from the add-item form's" do
      item = create(:recipe_item, recipe: cake, component: cream, quantity: 2, unit: "unidade")

      get edit_admin_recipe_item_path(cake, item)

      page = Nokogiri::HTML(response.body)
      expect(page.css("[id]").map { |node| node["id"] }.tally.select { |_, count| count > 1 }.keys).to be_empty
      # Each label points at the field beside it.
      row_label = page.at_css("tbody label[for$=quantity]")
      expect(page.at_css("tbody input##{row_label["for"]}")).to be_present
      add_form_label = page.css("label[for$=quantity]").reject { |label| label.ancestors("tbody").any? }.sole
      expect(add_form_label["for"]).not_to eq(row_label["for"])
    end

    it "names each figure inside the row, for the phone, where there are no column headings" do
      create(:recipe_item, recipe: cake, component: cream, quantity: 2, unit: "unidade")

      get admin_recipe_path(cake)

      labels = Nokogiri::HTML(response.body).css("tbody tr td span[class~='xl:hidden']").map { |span| span.text.squish }
      expect(labels).to eq([ "Quantidade", "Peso aprox.", "Custo" ])
    end
  end

  describe "GET /admin/recipes/:id" do
    # The "você está em" bar: [text, href] of each step, the current one last.
    def breadcrumbs
      Nokogiri::HTML(response.body).css("nav[aria-label='Você está em'] li").map do |crumb|
        [ crumb.text.delete("←›").squish, crumb.at_css("a")&.[]("href") ]
      end
    end

    it "says it is a recipe screen" do
      get admin_recipe_path(create(:recipe, name: "Recheio"))

      expect(Nokogiri::HTML(response.body).at_css("h1").parent.previous_element.text).to eq("Receita")
      expect(response.body).to include("<title>Receita: Recheio — Admin</title>")
    end

    it "shows the way from the product it was opened from" do
      recipe = create(:recipe, name: "Recheio")
      product = create(:product, name: "Bolo de Pote")

      get admin_recipe_path(recipe, trail: "product-#{product.id}")

      expect(breadcrumbs).to eq([
        [ "Seção Produtos", admin_products_path ],
        [ "Produto Bolo de Pote", admin_product_path(product) ],
        [ "Você está aqui · Receita Recheio", nil ]
      ])
    end

    it "goes back to the recipe that uses it, which still knows its own way back" do
      product = create(:product)
      cake = create(:recipe, name: "Massa")
      filling = create(:recipe, yield_unit: "unidade")
      create(:recipe_item, recipe: cake, component: filling, quantity: 1, unit: "unidade")

      get admin_recipe_path(cake, trail: "product-#{product.id}")
      expect(response.body).to include(
        CGI.escapeHTML(admin_recipe_path(filling, trail: "product-#{product.id},recipe-#{cake.id}"))
      )

      get admin_recipe_path(filling, trail: "product-#{product.id},recipe-#{cake.id}")
      expect(breadcrumbs[2]).to eq([ "Receita Massa", admin_recipe_path(cake, trail: "product-#{product.id}") ])
    end

    it "keeps the way back on everything that returns to the screen" do
      product = create(:product)
      recipe = create(:recipe, status: "incomplete")
      create(:recipe_item, recipe: recipe)
      path = ->(helper, *args) { CGI.escapeHTML(send(helper, *args, trail: "product-#{product.id}")) }

      get admin_recipe_path(recipe, trail: "product-#{product.id}")

      item = recipe.items.first
      expect(response.body).to include(
        path.(:admin_recipe_items_path, recipe), path.(:admin_recipe_item_path, recipe, item),
        path.(:edit_admin_recipe_item_path, recipe, item), path.(:edit_admin_recipe_path, recipe),
        %(action="#{path.(:admin_recipe_path, recipe)}")
      )
    end

    it "starts at the recipe list when not opened from elsewhere" do
      recipe = create(:recipe, name: "Recheio")

      get admin_recipe_path(recipe)
      expect(breadcrumbs).to eq([ [ "Seção Receitas", admin_recipes_path ], [ "Você está aqui · Receita Recheio", nil ] ])

      get admin_recipe_path(recipe, trail: "product-0")
      expect(breadcrumbs).to eq([ [ "Seção Receitas", admin_recipes_path ], [ "Você está aqui · Receita Recheio", nil ] ])
    end

    it "shows the composition and the cost per yield" do
      recipe = create(:recipe, yield_quantity: 10, yield_unit: "porcao")
      rice = create(:ingredient, name: "Arroz", base_unit: "kg")
      create(:purchase, ingredient: rice, quantity: 5, unit: "kg", amount_paid: "32.00")
      create(:recipe_item, recipe: recipe, component: rice, quantity: 1, unit: "kg")

      get admin_recipe_path(recipe)

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Arroz")
      expect(response.body).to include("R$ 0,64")
      expect(response.body).to include("Custo por porção", "10 porções")
      expect(response.body).to include("Completa")
    end

    it "shows the approximate weight from the ingredients, per unit, and what it leaves out" do
      recipe = create(:recipe, yield_quantity: 20, yield_unit: "unidade")
      condensed = create(:ingredient, name: "Leite Condensado", base_unit: "kg")
      cream = create(:ingredient, name: "Creme de Leite", base_unit: "kg")
      eggs = create(:ingredient, name: "Ovo", base_unit: "unidade")
      create(:recipe_item, recipe: recipe, component: condensed, quantity: 790, unit: "g")
      create(:recipe_item, recipe: recipe, component: cream, quantity: 400, unit: "g")
      create(:recipe_item, recipe: recipe, component: eggs, quantity: 2, unit: "unidade")

      get admin_recipe_path(recipe)

      expect(response.body).to include("Peso aproximado (sólido)", "≈ 1,19 kg", "≈ 60 g", "por unidade")
      expect(response.body).to include("Não inclui 2 unidades de Ovo")
    end

    it "warns when the declared yield is far from what goes in" do
      recipe = create(:recipe, yield_quantity: 1, yield_unit: "g")
      create(:recipe_item, recipe: recipe, component: create(:ingredient, base_unit: "kg"), quantity: 633, unit: "g")

      get admin_recipe_path(recipe)

      expect(response.body).to include("Confira o rendimento", "O rendimento cadastrado (1 g)", "≈ 633 g")
    end

    it "does not warn when the declared yield matches the ingredients" do
      recipe = create(:recipe, yield_quantity: 600, yield_unit: "g")
      create(:recipe_item, recipe: recipe, component: create(:ingredient, base_unit: "kg"), quantity: 633, unit: "g")

      get admin_recipe_path(recipe)

      expect(response.body).not_to include("Confira o rendimento")
    end

    it "calls a recipe that is mostly milk liquid, in litres" do
      recipe = create(:recipe, yield_quantity: 500, yield_unit: "ml")
      milk = create(:ingredient, name: "Leite", base_unit: "l")
      create(:recipe_item, recipe: recipe, component: milk, quantity: 1.5, unit: "l")

      get admin_recipe_path(recipe)

      expect(response.body).to include("Peso aproximado (líquido)", "≈ 1,5 l")
    end

    it "shows a line in a household measure with its equivalent and cost" do
      recipe = create(:recipe, yield_quantity: 1, yield_unit: "unidade")
      sugar = create(:ingredient, name: "Açúcar", base_unit: "kg")
      create(:purchase, ingredient: sugar, quantity: 1, unit: "kg", amount_paid: "5.00")
      create(:measure_conversion, :for_ingredient, ingredient: sugar, measure: "colher_sopa", quantity: 12)
      create(:recipe_item, recipe: recipe, component: sugar, quantity: 2, unit: "colher_sopa")

      get admin_recipe_path(recipe)

      expect(response.body).to include("2 colheres de sopa")
      expect(response.body).to include("≈ 24 g")
      expect(response.body).to include("R$ 0,12")
    end

    it "warns about ingredients with no purchases" do
      recipe = create(:recipe)
      create(:recipe_item, recipe: recipe, component: create(:ingredient, name: "Sal"))

      get admin_recipe_path(recipe)

      expect(response.body).to include("Custo subestimado")
    end
  end

  describe "POST /admin/recipes" do
    it "creates a recipe" do
      expect {
        post admin_recipes_path, params: {
          recipe: { name: "Vinagrete", category_id: recipe_category("Calda").id,
                    yield_quantity: "10", yield_unit: "porcao", active: true }
        }
      }.to change(Recipe, :count).by(1)

      expect(response).to redirect_to(admin_recipe_path(Recipe.last))
      expect(Recipe.last).to be_incomplete
      expect(Recipe.last.category_name).to eq("Calda")
    end

    it "re-renders with errors for a zero yield" do
      expect {
        post admin_recipes_path, params: {
          recipe: { name: "Vinagrete", yield_quantity: "0", yield_unit: "porcao" }
        }
      }.not_to change(Recipe, :count)

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe "PATCH /admin/recipes/:id" do
    it "updates a recipe" do
      recipe = create(:recipe)

      patch admin_recipe_path(recipe), params: { recipe: { name: "Novo nome" } }

      expect(response).to redirect_to(admin_recipe_path(recipe))
      expect(recipe.reload.name).to eq("Novo nome")
    end

    it "marks a recipe complete from its page" do
      recipe = create(:recipe, :incomplete)

      get admin_recipe_path(recipe)
      button = Nokogiri::HTML(response.body).css("form[action='#{admin_recipe_path(recipe)}'] button")
                       .find { |b| b.text.include?("Marcar como completa") }
      expect(button).to be_present

      patch admin_recipe_path(recipe), params: { recipe: { status: "complete" } }

      expect(response).to redirect_to(admin_recipe_path(recipe))
      expect(recipe.reload).to be_complete
      expect(flash[:notice]).to eq("Receita marcada como completa.")
    end

    it "does not offer to mark an already complete recipe" do
      recipe = create(:recipe)

      get admin_recipe_path(recipe)

      expect(response.body).not_to include("Marcar como completa")
    end
  end

  describe "DELETE /admin/recipes/:id" do
    it "removes a recipe" do
      recipe = create(:recipe)

      expect { delete admin_recipe_path(recipe) }.to change(Recipe, :count).by(-1)
    end

    it "refuses to remove a recipe used by another recipe" do
      sub_recipe = create(:recipe)
      create(:recipe_item, :for_recipe, recipe: create(:recipe), component: sub_recipe)

      expect { delete admin_recipe_path(sub_recipe) }.not_to change(Recipe, :count)

      expect(response).to redirect_to(admin_recipes_path)
      expect(flash[:alert]).to be_present
    end
  end

  describe "GET /admin/recipes with a status filter" do
    it "shows only the recipes with that status" do
      incomplete = create(:recipe, :incomplete, name: "Massa Pendente")
      complete = create(:recipe, name: "Massa Conferida")

      get admin_recipes_path(status: "incomplete")

      expect(response.body).to include(incomplete.name)
      expect(response.body).not_to include(complete.name)
    end

    it "shows every recipe when no filter is given" do
      incomplete = create(:recipe, :incomplete, name: "Massa Pendente")
      complete = create(:recipe, name: "Massa Conferida")

      get admin_recipes_path

      expect(response.body).to include(incomplete.name, complete.name)
    end

    # A hand-edited or stale `?status=` should not blank the screen.
    it "falls back to every recipe for an unrecognised status" do
      recipe = create(:recipe, name: "Massa Conferida")

      get admin_recipes_path(status: "banana")

      expect(response).to have_http_status(:success)
      expect(response.body).to include(recipe.name)
    end

    it "says so when the filter matches nothing" do
      create(:recipe, name: "Massa Conferida")

      get admin_recipes_path(status: "incomplete")

      expect(response.body).to include("Nenhuma receita com esse status")
    end

    # As abas são montadas por um partial compartilhado que reconstruía a URL do
    # zero, descartando busca e categoria a cada clique.
    it "keeps the search term in the status tab links" do
      create(:recipe, name: "Massa Conferida")

      get admin_recipes_path(q: { name_unaccented_or_category_unaccented_i_cont: "massa" })

      expect(response.body).to include("q%5Bname_unaccented_or_category_unaccented_i_cont%5D=massa")
    end
  end

  describe "GET /admin/recipes with a search term" do
    def search(term, **params)
      get admin_recipes_path(q: { name_unaccented_or_category_unaccented_i_cont: term }, **params)
    end

    it "matches by name, ignoring case and accents" do
      found = create(:recipe, name: "Pão de Ló Branco")
      other = create(:recipe, name: "Bolo de Fubá")

      search "pao de lo"

      expect(response.body).to include(found.name)
      expect(response.body).not_to include(other.name)
    end

    it "matches by category" do
      found = create(:recipe, name: "Creme Qualquer", category: recipe_category("Recheio"))
      other = create(:recipe, name: "Massa Qualquer", category: recipe_category("Massa Base"))

      search "recheio"

      expect(response.body).to include(found.name)
      expect(response.body).not_to include(other.name)
    end

    # Um "%" digitado tem de ser um caractere literal, não um curinga que
    # devolve o cadastro inteiro.
    it "treats SQL wildcards as literal characters" do
      create(:recipe, name: "Bolo Simples")

      search "%"

      expect(response.body).to include("Nenhuma receita encontrada")
    end

    it "combines the search with the status filter" do
      create(:recipe, :incomplete, name: "Massa Pendente")
      create(:recipe, name: "Massa Conferida")

      search "massa", status: "incomplete"

      expect(response.body).to include("Massa Pendente")
      expect(response.body).not_to include("Massa Conferida")
    end

    it "shows every recipe for a blank term" do
      recipe = create(:recipe, name: "Massa Conferida")

      search "   "

      expect(response.body).to include(recipe.name)
    end
  end

  describe "GET /admin/recipes/new" do
    it "offers the registered categories and a dialog to create a new one" do
      recipe_category("Recheio")

      get new_admin_recipe_path

      page = Nokogiri::HTML(response.body)
      expect(page.css("#recipe_category_id option").map(&:text)).to eq([ "Sem categoria", "Recheio" ])
      expect(page.at_css("dialog form#new_recipe_category_form")).to be_present
      expect(page.at_css("form form")).to be_nil
    end
  end

  describe "GET /admin/recipes with a category filter" do
    it "shows only the recipes in that category" do
      found = create(:recipe, name: "Creme Qualquer", category: recipe_category("Recheio"))
      other = create(:recipe, name: "Massa Qualquer", category: recipe_category("Massa Base"))

      get admin_recipes_path(category: "Recheio")

      expect(response.body).to include(found.name)
      expect(response.body).not_to include(other.name)
    end

    it "groups the uncategorized recipes under their own heading" do
      recipe = create(:recipe, name: "Receita Solta", category: nil)
      create(:recipe, name: "Massa Qualquer", category: recipe_category("Massa Base"))

      get admin_recipes_path(category: Recipe::BLANK_CATEGORY)

      expect(response.body).to include(recipe.name)
      expect(response.body).to include("Sem categoria")
    end

    it "renders each category as a collapsible group, open by default" do
      create(:recipe, name: "Creme Qualquer", category: recipe_category("Recheio"))
      create(:recipe, name: "Massa Qualquer", category: recipe_category("Massa Base"))

      get admin_recipes_path

      groups = Nokogiri::HTML(response.body).css("details[open]")
      expect(groups.map { |group| group.at_css("summary h2").text }).to eq([ "Massa Base", "Recheio" ])
    end
  end

  describe "PATCH /admin/recipes/:id with an image" do
    it "attaches the image" do
      recipe = create(:recipe)

      patch admin_recipe_path(recipe), params: { recipe: { image: banner_file } }

      expect(recipe.reload.image).to be_attached
    end
  end
end
