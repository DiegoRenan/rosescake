module Admin
  class IngredientCategoriesController < BaseController
    before_action :set_ingredient_category, only: %i[edit update destroy]

    def index
      @ingredient_categories = policy_scope(IngredientCategory).ordered
      @ingredient_counts = Ingredient.group(:category_id).count
    end

    def new
      @ingredient_category = IngredientCategory.new
      authorize @ingredient_category
    end

    # Also answers the "Nova categoria" dialog of the ingredient form (`inline`)
    # over Turbo Stream: the new category comes back already selected in that
    # form, so the ingredient being typed is never lost. The CRUD screen's own
    # form also accepts Turbo Stream, hence the explicit flag.
    def create
      @ingredient_category = IngredientCategory.new(ingredient_category_params)
      authorize @ingredient_category
      saved = @ingredient_category.save

      if params[:inline].present? && request.format.turbo_stream?
        render :create, status: saved ? :ok : :unprocessable_entity
      elsif saved
        redirect_to admin_ingredient_categories_path, notice: "Categoria criada com sucesso."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @ingredient_category.update(ingredient_category_params)
        redirect_to admin_ingredient_categories_path, notice: "Categoria atualizada com sucesso."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    # `dependent: :restrict_with_error` keeps a category that still has
    # ingredients, so the return value has to be checked.
    def destroy
      if @ingredient_category.destroy
        redirect_to admin_ingredient_categories_path, notice: "Categoria removida."
      else
        redirect_to admin_ingredient_categories_path, alert: @ingredient_category.errors.full_messages.to_sentence
      end
    end

    private

    def set_ingredient_category
      @ingredient_category = IngredientCategory.find(params[:id])
      authorize @ingredient_category
    end

    def ingredient_category_params
      params.require(:ingredient_category).permit(:name)
    end
  end
end
