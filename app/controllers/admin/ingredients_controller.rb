module Admin
  class IngredientsController < BaseController
    before_action :set_ingredient, only: %i[edit update destroy]

    def index
      @ingredients = policy_scope(Ingredient).ordered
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
      params.require(:ingredient).permit(:name, :category, :base_unit, :waste_percentage,
                                         :cooking_factor, :notes, :active)
    end
  end
end
