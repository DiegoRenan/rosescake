require "rails_helper"

RSpec.describe "Admin::ProductComponents" do
  before { sign_in create(:admin_user) }

  let(:product) { create(:product) }

  describe "GET /admin/products/:id" do
    it "shows the composition and the estimated cost" do
      meat = create(:ingredient, name: "Picanha", base_unit: "kg")
      create(:purchase, ingredient: meat, quantity: 12, unit: "kg", amount_paid: "720.00")
      create(:product_component, product: product, component: meat, quantity: 1, unit: "kg", basis: "fixed")

      get admin_product_path(product)

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Picanha")
      expect(response.body).to include("R$ 60,00")
    end

    it "asks for a headcount when a per_person component needs one" do
      meat = create(:ingredient, base_unit: "kg")
      create(:purchase, ingredient: meat, quantity: 12, unit: "kg", amount_paid: "720.00")
      create(:product_component, :per_person, product: product, component: meat, quantity: 300, unit: "g")

      get admin_product_path(product)

      expect(response).to have_http_status(:success)
      expect(response.body).to include("informe a quantidade de pessoas")
    end

    it "costs a per_person component once a headcount is given" do
      meat = create(:ingredient, base_unit: "kg")
      create(:purchase, ingredient: meat, quantity: 12, unit: "kg", amount_paid: "720.00")
      create(:product_component, :per_person, product: product, component: meat, quantity: 300, unit: "g")

      get admin_product_path(product, people_count: 50)

      expect(response.body).to include("R$ 900,00")
    end
  end

  describe "POST /admin/products/:product_id/components" do
    it "adds a recipe to the composition" do
      recipe = create(:recipe, yield_unit: "porcao")

      expect {
        post admin_product_components_path(product), params: {
          product_component: {
            component: "Recipe-#{recipe.id}", quantity: "1", unit: "porcao", basis: "per_person"
          }
        }
      }.to change(ProductComponent, :count).by(1)

      expect(response).to redirect_to(admin_product_path(product))
      expect(product.components.first).to be_per_person
    end

    it "rejects an incompatible unit" do
      ingredient = create(:ingredient, base_unit: "kg")

      expect {
        post admin_product_components_path(product), params: {
          product_component: { component: "Ingredient-#{ingredient.id}", quantity: "1", unit: "l", basis: "fixed" }
        }
      }.not_to change(ProductComponent, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("não é compatível")
    end

    it "keeps what was typed when the line does not save" do
      ingredient = create(:ingredient, base_unit: "kg")

      post admin_product_components_path(product), params: {
        product_component: {
          component: "Ingredient-#{ingredient.id}", quantity: "3/10", unit: "l", basis: "per_person"
        }
      }

      form = Nokogiri::HTML(response.body).at_css("form[action='#{admin_product_components_path(product)}']")
      expect(form.at_css("option[selected][value='Ingredient-#{ingredient.id}']")).to be_present
      expect(form.at_css("input[name='product_component[quantity]']")["value"]).to eq("0,3")
      expect(form.at_css("select[name='product_component[unit]'] option[selected]")["value"]).to eq("l")
      expect(form.at_css("select[name='product_component[basis]'] option[selected]")["value"]).to eq("per_person")
    end

    it "refuses to add an incomplete recipe" do
      recipe = create(:recipe, :incomplete, yield_unit: "porcao")

      expect {
        post admin_product_components_path(product), params: {
          product_component: {
            component: "Recipe-#{recipe.id}", quantity: "1", unit: "porcao", basis: "fixed"
          }
        }
      }.not_to change(ProductComponent, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("está incompleta")
    end

    it "does not offer an incomplete recipe in the picker" do
      create(:recipe, :incomplete, name: "Massa Pela Metade", yield_unit: "porcao")
      create(:recipe, :review, name: "Recheio Em Revisao", yield_unit: "porcao")

      get admin_product_path(product)

      expect(response.body).not_to include("Massa Pela Metade")
      expect(response.body).to include("Recheio Em Revisao")
    end

    it "refuses a component type outside the whitelist" do
      other_product = create(:product)

      expect {
        post admin_product_components_path(product), params: {
          product_component: { component: "Product-#{other_product.id}", quantity: "1", unit: "kg", basis: "fixed" }
        }
      }.not_to change(ProductComponent, :count)
    end
  end

  describe "DELETE /admin/products/:product_id/components/:id" do
    it "removes the component" do
      component = create(:product_component, product: product)

      expect {
        delete admin_product_component_path(product, component)
      }.to change(ProductComponent, :count).by(-1)
    end
  end
end
