module Admin
  class CategoriesController < BaseController
    before_action :set_category, only: %i[edit update destroy]

    def index
      @categories = policy_scope(Category).order(:position, :name)
    end

    def new
      @category = Category.new
      authorize @category
    end

    def create
      @category = Category.new(category_params)
      authorize @category
      if @category.save
        redirect_to admin_categories_path, notice: "Categoria criada com sucesso."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @category.update(category_params)
        redirect_to admin_categories_path, notice: "Categoria atualizada com sucesso."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @category.destroy
      redirect_to admin_categories_path, notice: "Categoria removida."
    end

    private

    def set_category
      @category = Category.find_by!(slug: params[:id])
      authorize @category
    end

    def category_params
      params.require(:category).permit(:name, :slug, :description, :position, :image)
    end
  end
end
