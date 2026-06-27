module Admin
  class ProductsController < BaseController
    before_action :set_product, only: %i[edit update destroy]

    def index
      @products = policy_scope(Product).includes(:category).order(:position, :name)
    end

    def new
      @product = Product.new
      authorize @product
    end

    def create
      @product = Product.new(product_params)
      authorize @product
      if @product.save
        redirect_to admin_products_path, notice: "Produto criado com sucesso."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @product.update(product_params)
        redirect_to admin_products_path, notice: "Produto atualizado com sucesso."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @product.destroy
      redirect_to admin_products_path, notice: "Produto removido."
    end

    private

    def set_product
      @product = Product.find(params[:id])
      authorize @product
    end

    def product_params
      params.require(:product).permit(
        :name, :description, :price, :min_quantity, :unit,
        :position, :active, :category_id, :image
      )
    end
  end
end
