require "rails_helper"

RSpec.describe "Admin::RecipeStatusChanges" do
  before { sign_in create(:admin_user) }

  def compose(product, recipe)
    create(:product_component, :for_recipe, product: product, component: recipe)
  end

  def nest(parent, child)
    create(:recipe_item, :for_recipe, recipe: parent, component: child)
  end

  describe "PATCH /admin/recipes/:id going incomplete" do
    it "redirects to the confirmation screen when products use the recipe" do
      recipe = create(:recipe, yield_unit: "porcao")
      compose(create(:product), recipe)

      patch admin_recipe_path(recipe), params: { recipe: { status: "incomplete" } }

      expect(response).to redirect_to(new_admin_recipe_status_change_path(recipe))
    end

    it "does not change the status until it is confirmed" do
      recipe = create(:recipe, yield_unit: "porcao")
      compose(create(:product), recipe)

      patch admin_recipe_path(recipe), params: { recipe: { status: "incomplete" } }

      expect(recipe.reload).to be_complete
    end

    it "keeps the other edits made on the same form" do
      recipe = create(:recipe, yield_unit: "porcao")
      compose(create(:product), recipe)

      patch admin_recipe_path(recipe), params: {
        recipe: { status: "incomplete", name: "Massa Revisada" }
      }

      expect(recipe.reload.name).to eq("Massa Revisada")
    end

    it "saves straight away when no product uses the recipe" do
      recipe = create(:recipe)

      patch admin_recipe_path(recipe), params: { recipe: { status: "incomplete" } }

      expect(response).to redirect_to(admin_recipe_path(recipe))
      expect(recipe.reload).to be_incomplete
    end

    it "saves straight away when the recipe only feeds another recipe" do
      recipe = create(:recipe, yield_unit: "porcao")
      nest(create(:recipe), recipe)

      patch admin_recipe_path(recipe), params: { recipe: { status: "incomplete" } }

      expect(recipe.reload).to be_incomplete
    end

    it "asks for confirmation when a product is reached through a sub-recipe" do
      leaf = create(:recipe, yield_unit: "porcao")
      top = create(:recipe, yield_unit: "porcao")
      nest(top, leaf)
      compose(create(:product), top)

      patch admin_recipe_path(leaf), params: { recipe: { status: "incomplete" } }

      expect(response).to redirect_to(new_admin_recipe_status_change_path(leaf))
      expect(leaf.reload).to be_complete
    end

    it "does not intercept a change to review" do
      recipe = create(:recipe, yield_unit: "porcao")
      compose(create(:product), recipe)

      patch admin_recipe_path(recipe), params: { recipe: { status: "review" } }

      expect(response).to redirect_to(admin_recipe_path(recipe))
      expect(recipe.reload).to be_review
    end
  end

  describe "GET /admin/recipes/:recipe_id/status_change/new" do
    it "lists the products that use the recipe" do
      recipe = create(:recipe, yield_unit: "porcao")
      product = create(:product, name: "Bolo de Ameixa")
      compose(product, recipe)

      get new_admin_recipe_status_change_path(recipe)

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Bolo de Ameixa")
    end
  end

  describe "POST /admin/recipes/:recipe_id/status_change" do
    it "keeps the recipe screen's way back through the confirmation" do
      recipe = create(:recipe, yield_unit: "porcao")
      compose(create(:product), recipe)

      patch admin_recipe_path(recipe, trail: "product-4"), params: { recipe: { status: "incomplete" } }
      expect(response).to redirect_to(new_admin_recipe_status_change_path(recipe, trail: "product-4"))

      post admin_recipe_status_change_path(recipe, trail: "product-4")
      expect(response).to redirect_to(admin_recipe_path(recipe, trail: "product-4"))
    end

    it "marks the recipe incomplete" do
      recipe = create(:recipe, yield_unit: "porcao")
      compose(create(:product), recipe)

      post admin_recipe_status_change_path(recipe)

      expect(response).to redirect_to(admin_recipe_path(recipe))
      expect(recipe.reload).to be_incomplete
    end

    it "moves the affected products to review" do
      recipe = create(:recipe, yield_unit: "porcao")
      product = create(:product)
      compose(product, recipe)

      perform_enqueued_jobs { post admin_recipe_status_change_path(recipe) }

      expect(product.reload).to be_review
    end

    it "enqueues the cascade rather than running it in the request" do
      recipe = create(:recipe, yield_unit: "porcao")
      product = create(:product)
      compose(product, recipe)

      post admin_recipe_status_change_path(recipe)

      expect(RecipeStatusCascadeJob).to have_been_enqueued.with(recipe.id)
      expect(product.reload).to be_complete
    end

    it "reaches a product through a chain of sub-recipes" do
      leaf = create(:recipe, yield_unit: "porcao")
      top = create(:recipe, yield_unit: "porcao")
      nest(top, leaf)
      product = create(:product)
      compose(product, top)

      perform_enqueued_jobs { post admin_recipe_status_change_path(leaf) }

      expect(product.reload).to be_review
    end

    it "keeps the recipe in the product composition" do
      recipe = create(:recipe, yield_unit: "porcao")
      product = create(:product)
      compose(product, recipe)

      perform_enqueued_jobs { post admin_recipe_status_change_path(recipe) }

      expect(product.reload.components.map(&:component)).to contain_exactly(recipe)
    end

    it "leaves a product that was already incomplete alone" do
      recipe = create(:recipe, yield_unit: "porcao")
      product = create(:product, :incomplete)
      compose(product, recipe)

      perform_enqueued_jobs { post admin_recipe_status_change_path(recipe) }

      expect(product.reload).to be_incomplete
    end

    it "does not touch products that do not use the recipe" do
      recipe = create(:recipe, yield_unit: "porcao")
      compose(create(:product), recipe)
      bystander = create(:product)

      perform_enqueued_jobs { post admin_recipe_status_change_path(recipe) }

      expect(bystander.reload).to be_complete
    end

    it "says the affected products are being updated" do
      recipe = create(:recipe, yield_unit: "porcao")
      compose(create(:product), recipe)
      compose(create(:product), recipe)

      post admin_recipe_status_change_path(recipe)

      # The cascade runs in the background, so no count is promised here.
      expect(flash[:notice]).to include("Os produtos afetados estão sendo atualizados")
    end

    it "leaves the product visible in the shop" do
      recipe = create(:recipe, yield_unit: "porcao")
      product = create(:product, active: true)
      compose(product, recipe)

      perform_enqueued_jobs { post admin_recipe_status_change_path(recipe) }

      # Status is costing maturity, not shop visibility.
      expect(product.reload).to be_active
      expect(Product.active).to include(product)
    end
  end
end
