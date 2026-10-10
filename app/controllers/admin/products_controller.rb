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
      @new_component = @product.components.build(basis: "fixed")
      @people_count = params[:people_count].presence&.to_i
    end

    def new
      # The price is suggested from the composition, which only exists after the
      # first save. Start at zero and inactive so a R$ 0,00 product never shows
      # up in the shop by accident.
      @product = Product.new(price: 0, active: false)
      authorize @product
    end

    def create
      @product = Product.new(product_params)
      authorize @product
      if @product.save
        # Straight to the show page: a new product has no composition yet, and
        # that is the only place to build one.
        redirect_to admin_product_path(@product),
                    notice: "Produto criado. Agora monte a composição para calcular o custo."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @product.update(product_params)
        # "Usar como preço de venda" on the composition screen returns there.
        destination = params[:return_to] == "composition" ? admin_product_path(@product) : admin_products_path
        redirect_to destination, notice: "Produto atualizado com sucesso."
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
        :position, :active, :status, :category_id, :image,
        :sold_by, :weight_min, :weight_max, :weight_step
      )
    end
  end
end
