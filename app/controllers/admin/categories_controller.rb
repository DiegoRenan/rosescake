module Admin
  class CategoriesController < BaseController
    include InlineCategoryCreation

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
      saved = @category.save

      # Só o nome vem do dialog do formulário de produto; o slug sai do nome e
      # descrição, posição e imagem ficam para a tela de categorias.
      if inline_category_request?
        render_inline_category(saved)
      elsif saved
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

    def owner_class = Product

    def category_params
      params.require(:category).permit(:name, :slug, :description, :position, :image)
    end
  end
end
