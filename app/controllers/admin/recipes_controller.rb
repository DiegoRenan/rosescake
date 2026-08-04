module Admin
  class RecipesController < BaseController
    before_action :set_recipe, only: %i[show edit update destroy]

    def index
      @recipes = policy_scope(Recipe).ordered
    end

    # The composition screen: lines in, cost out.
    def show
      @price_book = Costing::PriceBook.new
      @items = @recipe.items.includes(:component)
      @new_item = @recipe.items.build(unit: "kg")
    end

    def new
      @recipe = Recipe.new
      authorize @recipe
    end

    def create
      @recipe = Recipe.new(recipe_params)
      authorize @recipe

      if @recipe.save
        redirect_to admin_recipe_path(@recipe), notice: "Receita criada. Adicione os ingredientes abaixo."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @recipe.update(recipe_params)
        redirect_to admin_recipe_path(@recipe), notice: "Receita atualizada com sucesso."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      if @recipe.destroy
        redirect_to admin_recipes_path, notice: "Receita removida."
      else
        redirect_to admin_recipes_path, alert: @recipe.errors.full_messages.to_sentence
      end
    end

    private

    def set_recipe
      @recipe = Recipe.find(params[:id])
      authorize @recipe
    end

    def recipe_params
      params.require(:recipe).permit(:name, :category, :yield_quantity, :yield_unit,
                                     :prep_time_minutes, :instructions, :notes, :active)
    end
  end
end
