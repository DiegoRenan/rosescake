class PagesController < ApplicationController
  def home
    @site_setting = SiteSetting.instance
    @categories = Category.ordered.includes(image_attachment: :blob)
    @featured_products = Product.active.ordered.includes(:category, image_attachment: :blob).limit(8)
    @trending_products = Product.active.ordered.includes(:category, image_attachment: :blob).limit(4)
    @cart = current_cart
  end
end
