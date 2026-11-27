module Admin
  class ProductsController < BaseController
    before_action :set_product, only: %i[show edit update]

    def index
      # `?status=` comes from the dashboard attention panel and the filter tabs.
      # An unrecognised value falls back to the full list.
      @status_filter = params[:status]
      @products = policy_scope(Product).unarchived.filtered_by_status(@status_filter)
                                       .includes(:category).order(:position, :name)
    end

    # Products taken off the list, newest first, each with a way back.
    def archived
      authorize Product, :index?
      @products = policy_scope(Product).archived.includes(:category).order(archived_at: :desc)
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
        # Ticked "Remover" on the main photo, and no new one picked to replace it.
        @product.image.purge_later if remove_image? && !params[:product][:image]
        # Editing starts from the composition screen, so it returns there; only
        # the active toggle on the index asks to go back to the list.
        destination = params[:return_to] == "index" ? admin_products_path : admin_product_path(@product)
        redirect_to destination, notice: "Produto atualizado com sucesso."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    private

    def remove_image?
      params.dig(:product, :remove_image) == "1"
    end

    def set_product
      @product = Product.find(params[:id])
      authorize @product
    end

    # The form sends back every photo already saved (by signed id) along with
    # the new uploads, since assigning `photos` replaces the whole set; the ones
    # ticked "Remover" are left out of it. A request without `photos` (the
    # active toggle, the suggested price) leaves them alone.
    def product_params
      permitted = params.require(:product).permit(
        :name, :description, :price, :min_quantity, :unit,
        :position, :active, :status, :category_id, :image,
        :sold_by, :weight_min, :weight_max, :weight_step, photos: [], tag_ids: []
      )
      removed = Array(params[:product][:remove_photos])
      permitted[:photos] -= removed if permitted[:photos] && removed.any?
      permitted
    end
  end
end
