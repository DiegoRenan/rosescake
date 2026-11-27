require "rails_helper"

RSpec.describe "Admin::Products" do
  before { sign_in create(:admin_user) }

  describe "GET /admin/products/new" do
    it "offers the categories, without a blank option, and a dialog to create a new one" do
      create(:category, name: "Doces")

      get new_admin_product_path

      page = Nokogiri::HTML(response.body)
      expect(page.css("#product_category_id option").map(&:text)).to eq([ "Doces" ])
      expect(page.at_css("dialog form#new_category_form")).to be_present
      expect(page.at_css("form form")).to be_nil
    end
  end

  describe "tags" do
    let!(:wedding) { create(:tag, name: "Casamento") }
    let!(:birthday) { create(:tag, name: "Aniversário") }

    def ticked_tags
      Nokogiri::HTML(response.body).css("input[name='product[tag_ids][]'][checked]").map { |input| input["value"].to_i }
    end

    it "offers every tag on the form, with a dialog to create another" do
      get new_admin_product_path

      page = Nokogiri::HTML(response.body)
      expect(page.css("#product_tag_options label").map { |label| label.text.strip }).to eq([ "Aniversário", "Casamento" ])
      expect(page.at_css("dialog form#new_tag_form")).to be_present
      expect(page.at_css("form form")).to be_nil
      expect(page.css("[id]").map { |node| node["id"] }.tally.select { |_, count| count > 1 }).to be_empty
    end

    it "saves the ticked tags and shows them on the product" do
      post admin_products_path, params: { product: {
        name: "Bem-casado", price: "5", category_id: create(:category).id, tag_ids: [ "", wedding.id, birthday.id ]
      } }

      product = Product.find_by!(name: "Bem-casado")
      expect(product.tags).to contain_exactly(wedding, birthday)

      get admin_product_path(product)
      expect(Nokogiri::HTML(response.body).css("ul[aria-label='Ideal para'] li").map { |tag| tag.text.strip })
        .to eq([ "Aniversário", "Casamento" ])

      get edit_admin_product_path(product)
      expect(ticked_tags).to contain_exactly(wedding.id, birthday.id)
    end

    it "removes every tag when none is left ticked" do
      product = create(:product, tags: [ wedding ])

      patch admin_product_path(product), params: { product: { tag_ids: [ "" ] } }

      expect(product.reload.tags).to be_empty
    end

    it "keeps the tags when the active toggle is used" do
      product = create(:product, tags: [ wedding ])

      patch admin_product_path(product), params: { product: { active: false }, return_to: "index" }

      expect(product.reload.tags).to eq([ wedding ])
    end

    it "changes nothing when the update is invalid, and keeps the ticks on the form" do
      product = create(:product, tags: [ wedding ])

      patch admin_product_path(product), params: { product: { name: "", tag_ids: [ "", birthday.id ] } }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(ticked_tags).to eq([ birthday.id ])
      expect(product.reload.tags).to eq([ wedding ])
    end
  end

  describe "POST /admin/products" do
    it "creates a product" do
      category = create(:category)

      expect {
        post admin_products_path, params: {
          product: {
            name: "Bolo de Cenoura", price: "59.90", min_quantity: 1,
            unit: "unidade", position: 0, active: true, category_id: category.id
          }
        }
      }.to change(Product, :count).by(1)

      expect(response).to redirect_to(admin_product_path(Product.last))
    end
  end

  describe "POST /admin/products sold by weight" do
    it "saves the weight range and shows the price per kg" do
      category = create(:category)

      post admin_products_path, params: { product: {
        name: "Bolo Chocomix", category_id: category.id, price: "85.36", unit: "unidade", min_quantity: 1,
        sold_by: "weight", weight_min: "1", weight_max: "3", weight_step: "0.5"
      } }

      product = Product.find_by!(name: "Bolo Chocomix")
      expect(product).to be_by_weight
      expect(product.weight_options.size).to eq(5)

      get admin_product_path(product)
      expect(response.body).to include("por kg")
    end
  end

  describe "PATCH /admin/products/:id" do
    it "updates a product" do
      product = create(:product)

      patch admin_product_path(product), params: { product: { name: "Novo nome" } }

      expect(response).to redirect_to(admin_product_path(product))
      expect(product.reload.name).to eq("Novo nome")
    end

    it "returns to the composition when the suggested price is applied there" do
      product = create(:product)

      patch admin_product_path(product), params: { product: { price: "120.00" } }

      expect(response).to redirect_to(admin_product_path(product))
      expect(product.reload.price).to eq(BigDecimal("120.00"))
    end
  end

  describe "GET /admin/products/new" do
    it "starts at price zero and inactive, to be priced from the composition" do
      get new_admin_product_path

      form = Nokogiri::HTML(response.body)
      expect(form.at_css("#product_price")["value"].to_d).to be_zero
      expect(form.at_css("input[type=checkbox]#product_active")["checked"]).to be_nil
    end
  end

  describe "GET /admin/products/:id with a composition" do
    it "shows the suggested price and a button to apply it" do
      flour = create(:ingredient, base_unit: "kg")
      create(:purchase, ingredient: flour, quantity: 1, unit: "kg", amount_paid: "60.00")
      product = create(:product, price: 0)
      create(:product_component, product: product, component: flour, quantity: 1, unit: "kg", basis: "fixed")
      SiteSetting.instance.update!(default_pricing_mode: "margin", default_pricing_value: 40)

      get admin_product_path(product)

      expect(response.body).to include("Preço sugerido")
      expect(response.body).to include("R$ 100,00")
      expect(response.body).to include("Usar como preço de venda")
    end

    it "warns next to the suggested price when the costing is under review" do
      flour = create(:ingredient, base_unit: "kg")
      create(:purchase, ingredient: flour, quantity: 1, unit: "kg", amount_paid: "60.00")
      product = create(:product, :review, price: 0)
      create(:product_component, product: product, component: flour, quantity: 1, unit: "kg", basis: "fixed")

      get admin_product_path(product)

      expect(response.body).to include("Em revisão")
      expect(response.body).to include("confira a composição")
    end

    it "does not warn when the costing is complete" do
      product = create(:product)
      create(:product_component, product: product)

      get admin_product_path(product)

      expect(response.body).to include("Completo")
      expect(response.body).not_to include("confira a composição")
    end

    it "offers the components through a searchable field backed by the real select" do
      product = create(:product)
      create(:ingredient, name: "Açúcar Cristal")
      create(:recipe, name: "Pão de Ló de Ninho")

      get admin_product_path(product)

      field = Nokogiri::HTML(response.body).at_css("[data-controller=combobox]")
      expect(field.at_css("button[aria-haspopup=listbox]")).to be_present
      expect(field.at_css("input[role=combobox]")).to be_present
      options = field.css("select[name='product_component[component]'] option").map(&:text)
      expect(options).to include("Açúcar Cristal", "Pão de Ló de Ninho (receita)")
    end
  end

  describe "GET /admin/products/:id where am I" do
    def breadcrumbs
      Nokogiri::HTML(response.body).css("nav[aria-label='Você está em'] li").map do |crumb|
        [ crumb.text.delete("←›").squish, crumb.at_css("a")&.[]("href") ]
      end
    end

    it "says it is a product screen and shows the way from the list" do
      product = create(:product, name: "Bolo de Pote")

      get admin_product_path(product)

      expect(Nokogiri::HTML(response.body).at_css("h1").parent.previous_element.text).to eq("Produto")
      expect(breadcrumbs).to eq([
        [ "Seção Produtos", admin_products_path ], [ "Você está aqui · Produto Bolo de Pote", nil ]
      ])
    end

    it "passes by the archived list for an archived product" do
      product = create(:product, name: "Bolo de Pote", archived_at: Time.current)

      get admin_product_path(product)

      expect(breadcrumbs.map(&:last)).to eq([ admin_products_path, archived_admin_products_path, nil ])
    end

    it "keeps the saved name on the edit screen" do
      product = create(:product, name: "Bolo de Pote")

      patch admin_product_path(product), params: { product: { name: "" } }

      expect(breadcrumbs).to eq([
        [ "Seção Produtos", admin_products_path ], [ "Produto Bolo de Pote", admin_product_path(product) ],
        [ "Você está aqui Editar", nil ]
      ])
      expect(Nokogiri::HTML(response.body).at_css("h1").text).to eq("Editar Bolo de Pote")
    end
  end

  describe "the way back on top of the screen" do
    def back_link
      Nokogiri::HTML(response.body).at_css("nav[aria-label='Você está em'] > a")
    end

    it "is a button to the step before, named after it" do
      product = create(:product, name: "Bolo de Pote")

      get admin_product_path(product)
      expect([ back_link.text.squish, back_link["href"], back_link["aria-label"] ])
        .to eq([ "← Voltar", admin_products_path, "Voltar para Produtos" ])

      get edit_admin_product_path(product)
      expect([ back_link["href"], back_link["aria-label"] ])
        .to eq([ admin_product_path(product), "Voltar para Bolo de Pote" ])
    end

    it "marks the current screen for screen readers" do
      product = create(:product, name: "Bolo de Pote")

      get admin_product_path(product)

      current = Nokogiri::HTML(response.body).css("nav[aria-label='Você está em'] [aria-current=page]")
      expect(current.map { |node| node.text.squish }).to eq([ "Você está aqui · Produto Bolo de Pote" ])
    end
  end

  describe "GET /admin/products/:id recipe links" do
    it "opens a recipe in the composition remembering the product, so Voltar comes back" do
      product = create(:product)
      recipe = create(:recipe)
      create(:product_component, product: product, component: recipe, quantity: 1, unit: recipe.yield_unit)

      get admin_product_path(product)

      expect(response.body).to include(%(href="#{admin_recipe_path(recipe, trail: "product-#{product.id}")}"))
    end

    it "opens a recipe's items, sub-recipes included, in a drawer with the way into the recipe" do
      product = create(:product)
      cream = create(:recipe, name: "Creme de Ninho").tap do |recipe|
        create(:recipe_item, recipe: recipe, component: create(:ingredient, name: "Leite Ninho", base_unit: "kg"),
                             quantity: 200, unit: "g")
      end
      cake = create(:recipe, name: "Bolo de Ninho", yield_quantity: 1, yield_unit: "unidade").tap do |recipe|
        create(:recipe_item, recipe: recipe, component: cream, quantity: 1, unit: cream.yield_unit)
      end
      component = create(:product_component, product: product, component: cake, quantity: 1, unit: "unidade")

      get admin_product_path(product)

      title_id = ActionView::RecordIdentifier.dom_id(component, :recipe_drawer_title)
      drawer = Nokogiri::HTML(response.body).at_css("[role=dialog][aria-labelledby=#{title_id}]")
      expect(drawer["class"]).to include("hidden")
      expect(drawer.text).to include("rende 1 unidade", "Creme de Ninho", "Leite Ninho", "200 g")
      expect(drawer.at_css("a")["href"]).to eq(admin_recipe_path(cake, trail: "product-#{product.id}"))
    end
  end

  describe "GET /admin/products/:id composition on a small screen" do
    it "names each figure inside the row, where there are no column headings" do
      product = create(:product)
      create(:product_component, product: product, component: create(:ingredient, base_unit: "kg"),
                                 quantity: 1, unit: "kg")

      get admin_product_path(product)

      labels = Nokogiri::HTML(response.body).css("tbody tr td span[class~='xl:hidden']").map { |span| span.text.squish }
      expect(labels).to eq([ "Quantidade", "Peso aprox.", "Base de cálculo" ])
    end
  end

  describe "GET /admin/products/:id approximate weight" do
    let(:product) { create(:product) }
    let(:filling) do
      create(:recipe, name: "Recheio", yield_quantity: 1, yield_unit: "unidade").tap do |recipe|
        create(:recipe_item, recipe: recipe, component: create(:ingredient, base_unit: "kg"), quantity: 800, unit: "g")
      end
    end

    it "shows each component's weight and the product's total" do
      create(:product_component, product: product, component: filling, quantity: 2, unit: "unidade")
      create(:product_component, product: product, component: create(:ingredient, base_unit: "unidade"),
                                 quantity: 1, unit: "unidade")

      get admin_product_path(product)

      expect(response.body).to include("Peso aprox.", "≈ 1,6 kg")
      expect(response.body).to include("Peso aproximado do produto (sólido)")
    end

    it "shows the per-person part apart until a headcount is given" do
      create(:product_component, product: product, component: filling, quantity: 1, unit: "unidade")
      create(:product_component, :per_person, product: product, component: create(:ingredient, base_unit: "kg"),
                                              quantity: 300, unit: "g")

      get admin_product_path(product)
      expect(response.body).to include("≈ 800 g", "+ 300 g por pessoa")

      get admin_product_path(product, people_count: 10)
      expect(response.body).to include("para 10 pessoas", "≈ 3,8 kg")
    end
  end

  describe "toggling active from the index" do
    it "deactivates an active product" do
      product = create(:product, active: true)

      patch admin_product_path(product), params: { product: { active: false }, return_to: "index" }

      expect(response).to redirect_to(admin_products_path)
      expect(product.reload).not_to be_active
    end

    it "reactivates an inactive product" do
      product = create(:product, active: false)

      patch admin_product_path(product), params: { product: { active: true }, return_to: "index" }

      expect(response).to redirect_to(admin_products_path)
      expect(product.reload).to be_active
    end

    it "renders a toggle button per product on the index" do
      product = create(:product, active: true)

      get admin_products_path

      expect(response.body).to include("Desativar #{product.name}")
    end
  end

  describe "GET /admin/products" do
    # Editing and the composition both live on the product screen; the list
    # only opens it, and products are never deleted.
    it "opens each product's composition, without edit or remove links" do
      product = create(:product)

      get admin_products_path

      expect(response.body).to include(admin_product_path(product), "Ver composição de #{product.name}")
      expect(response.body).not_to include(edit_admin_product_path(product))
      expect(response.body).not_to include("Remover")
    end
  end

  describe "GET /admin/products/:id add-item card" do
    it "invites the first item while the composition is empty" do
      product = create(:product)

      get admin_product_path(product)

      expect(response.body).to include("Adicione o primeiro item ao produto")
    end

    it "asks about one more item once the composition has some" do
      product = create(:product)
      create(:product_component, product: product, component: create(:ingredient), quantity: 300, unit: "g")

      get admin_product_path(product)

      expect(response.body).to include("Deseja adicionar mais um item ao produto?")
    end
  end

  describe "POST /admin/products/:product_id/archive" do
    it "archives the product, keeping it in the database, and returns to the list" do
      product = create(:product, name: "Bolo Antigo", active: true)

      expect {
        post admin_product_archive_path(product)
      }.not_to change(Product, :count)

      expect(response).to redirect_to(admin_products_path)
      expect(product.reload).to be_archived
      expect(product).not_to be_active
    end

    it "no longer lists the archived product" do
      create(:product, name: "Bolo Antigo", archived_at: Time.current)
      create(:product, name: "Bolo Atual")

      get admin_products_path

      expect(response.body).to include("Bolo Atual")
      expect(response.body).not_to include("Bolo Antigo")
    end

    it "offers the archive button on the product screen, and a notice once archived" do
      product = create(:product)

      get admin_product_path(product)
      expect(response.body).to include("Arquivar produto", admin_product_archive_path(product))

      product.archive!
      get admin_product_path(product)
      expect(response.body).to include("arquivado</strong>")
      expect(response.body).not_to include("Arquivar produto")
    end
  end

  describe "GET /admin/products/archived" do
    it "lists only the archived products, each with a restore button" do
      archived = create(:product, name: "Bolo Antigo", archived_at: Time.zone.local(2026, 10, 1))
      create(:product, name: "Bolo Atual")

      get archived_admin_products_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Bolo Antigo", "01/10/2026", "Restaurar #{archived.name}")
      expect(response.body).not_to include("Bolo Atual")
    end

    it "says so when nothing is archived" do
      get archived_admin_products_path

      expect(response.body).to include("Nenhum produto arquivado.")
    end

    it "is linked from the product list" do
      get admin_products_path

      expect(response.body).to include(archived_admin_products_path)
    end
  end

  describe "DELETE /admin/products/:product_id/archive" do
    it "restores the product to the list, still inactive" do
      product = create(:product, name: "Bolo Antigo", active: true)
      product.archive!

      delete admin_product_archive_path(product)

      expect(response).to redirect_to(admin_product_path(product))
      expect(product.reload).not_to be_archived
      expect(product).not_to be_active

      get admin_products_path
      expect(response.body).to include("Bolo Antigo")
    end

    it "offers the restore button on an archived product's screen" do
      product = create(:product)
      product.archive!

      get admin_product_path(product)

      expect(response.body).to include("Restaurar #{product.name}", archived_admin_products_path)
    end
  end

  it "has no route to delete a product" do
    expect {
      Rails.application.routes.recognize_path("/admin/products/1", method: :delete)
    }.to raise_error(ActionController::RoutingError)
  end

  describe "GET /admin/products with a status filter" do
    it "shows only the products with that status" do
      reviewing = create(:product, :review, name: "Bolo em Revisão")
      complete = create(:product, name: "Bolo Conferido")

      get admin_products_path(status: "review")

      expect(response.body).to include(reviewing.name)
      expect(response.body).not_to include(complete.name)
    end

    it "shows every product when no filter is given" do
      reviewing = create(:product, :review, name: "Bolo em Revisão")
      complete = create(:product, name: "Bolo Conferido")

      get admin_products_path

      expect(response.body).to include(reviewing.name, complete.name)
    end

    # A hand-edited or stale `?status=` should not blank the screen.
    it "falls back to every product for an unrecognised status" do
      product = create(:product, name: "Bolo Conferido")

      get admin_products_path(status: "banana")

      expect(response).to have_http_status(:success)
      expect(response.body).to include(product.name)
    end

    it "says so when the filter matches nothing" do
      create(:product, name: "Bolo Conferido")

      get admin_products_path(status: "incomplete")

      expect(response.body).to include("Nenhum produto com esse status")
    end
  end

  describe "product photos" do
    it "removes the main photo when ticked to remove" do
      product = create(:product)
      product.image.attach(banner_file)

      patch admin_product_path(product), params: { product: { remove_image: "1" } }

      expect(product.reload.image).not_to be_attached
    end

    it "keeps the main photo when not ticked" do
      product = create(:product)
      product.image.attach(banner_file)

      patch admin_product_path(product), params: { product: { active: false } }

      expect(product.reload.image).to be_attached
    end

    it "adds several photos at once" do
      product = create(:product)

      patch admin_product_path(product), params: { product: { photos: [ "", banner_file, banner_file ] } }

      expect(response).to redirect_to(admin_product_path(product))
      expect(product.reload.photos.count).to eq(2)
    end

    it "keeps the saved photos when more are added and drops the ones ticked to remove" do
      product = create(:product)
      product.photos.attach(banner_file, banner_file)
      kept, removed = product.photos.to_a

      patch admin_product_path(product), params: { product: {
        photos: [ "", kept.signed_id, removed.signed_id, banner_file ],
        remove_photos: [ removed.signed_id ]
      } }

      photos = product.reload.photos
      expect(photos.count).to eq(2)
      expect(photos.map(&:blob_id)).to include(kept.blob_id)
      expect(photos.map(&:blob_id)).not_to include(removed.blob_id)
    end

    it "leaves the photos alone when the form does not send them" do
      product = create(:product)
      product.photos.attach(banner_file)

      patch admin_product_path(product), params: { product: { active: false } }

      expect(product.reload.photos.count).to eq(1)
    end

    it "shows the saved photos on the edit form, each with a way to remove it" do
      product = create(:product)
      product.photos.attach(banner_file)

      get edit_admin_product_path(product)

      form = Nokogiri::HTML(response.body)
      photo = product.photos.first
      expect(form.at_css("input[type=hidden][name='product[photos][]'][value='#{photo.signed_id}']")).to be_present
      expect(form.at_css("input[type=checkbox][name='product[remove_photos][]'][value='#{photo.signed_id}']")).to be_present
      expect(form.at_css("input[type=file][name='product[photos][]'][multiple]")).to be_present
    end
  end
end
