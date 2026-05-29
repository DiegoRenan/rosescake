class PagesController < ApplicationController
  def home
    @categories = Category.ordered
    @featured_products = Product.active.ordered.includes(:category, image_attachment: :blob).limit(8)
    @cart = current_cart
  end
end
