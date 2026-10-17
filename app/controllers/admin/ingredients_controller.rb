module Admin
  class IngredientsController < BaseController
    # The index doubles as the place to pick a new recipe's ingredients.
    include RecipeDrafting

    before_action :set_ingredient, only: %i[edit update destroy]

    # Mesmo desenho do índice de receitas: categoria e termo se somam, e um só
    # PriceBook serve a página inteira.
    def index
      @category_filter = params[:category]
      @search = policy_scope(Ingredient).filtered_by_category(@category_filter).ransack(params[:q])
      @ingredients = @search.result.ordered
      @query = params.dig(:q, :name_unaccented_or_category_unaccented_i_cont).to_s.strip

      @categories = Ingredient.categories
      @has_uncategorized = Ingredient.uncategorized?
      @price_book = Costing::PriceBook.new
    end

    def new
      @ingredient = Ingredient.new
      authorize @ingredient
    end

    def create
      @ingredient = Ingredient.new(ingredient_params)
      authorize @ingredient

      if @ingredient.save
        redirect_to admin_ingredients_path, notice: "Ingrediente criado com sucesso."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @ingredient.update(ingredient_params)
        redirect_to admin_ingredients_path, notice: "Ingrediente atualizado com sucesso."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    # `dependent: :restrict_with_error` makes destroy fail for an ingredient that
    # is still used somewhere, so the return value has to be checked.
    def destroy
      if @ingredient.destroy
        redirect_to admin_ingredients_path, notice: "Ingrediente removido."
      else
        redirect_to admin_ingredients_path, alert: @ingredient.errors.full_messages.to_sentence
      end
    end

    private

    def set_ingredient
      @ingredient = Ingredient.find(params[:id])
      authorize @ingredient
    end

    def ingredient_params
      params.require(:ingredient).permit(:name, :category_id, :base_unit, :waste_percentage,
                                         :cooking_factor, :notes, :active)
    end
  end
end
