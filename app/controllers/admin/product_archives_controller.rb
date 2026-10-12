module Admin
  # Archiving takes a product out of the admin list and the shop for good,
  # while keeping the row for the orders that already reference it.
  class ProductArchivesController < BaseController
    before_action :set_product

    def create
      @product.archive!

      redirect_to admin_products_path, notice: "#{@product.name} foi arquivado e não aparece mais na lista nem na loja."
    end

    # Restoring brings the product back to the list, still inactive.
    def destroy
      @product.restore!

      redirect_to admin_product_path(@product),
                  notice: "#{@product.name} foi restaurado. Ele está desativado: ative para mostrar na loja."
    end

    private

    def set_product
      @product = Product.find(params[:product_id])
      authorize @product, :update?
    end
  end
end
