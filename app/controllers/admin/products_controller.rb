module Admin
  class ProductsController < BaseController
    before_action :set_product, only: %i[show edit update destroy]

    def index
      # `?status=` comes from the dashboard attention panel and the filter tabs.
      # An unrecognised value falls back to the full list.
      @status_filter = params[:status]
      @products = policy_scope(Product).filtered_by_status(@status_filter)
                                       .includes(:category).order(:position, :name)
    end

    # The composition screen: which recipes and ingredients make up this product,
    # and what that costs against the price being charged.
    def show
      @price_book = Costing::PriceBook.new
      @components = @product.components.includes(:component)
      @new_component = @product.components.build(unit: "kg", basis: "fixed")
      @people_count = params[:people_count].presence&.to_i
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
        :position, :active, :status, :category_id, :image
      )
    end
  end
end
