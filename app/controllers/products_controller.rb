class ProductsController < ApplicationController
  def index
    @categories = Category.ordered
    @selected_category = if params[:category_id].present?
      Category.find_by(id: params[:category_id])
    end

    @products = Product.active.ordered.includes(:category, image_attachment: :blob)
    @products = @products.for_category(@selected_category) if @selected_category

    @cart = current_cart
  end
end
