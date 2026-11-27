class ProductsController < ApplicationController
  def index
    @categories = Category.ordered
    @selected_category = if params[:category_id].present?
      Category.find_by(id: params[:category_id])
    end

    @tags = Tag.in_shop.ordered
    @selected_tag = if params[:tag_id].present?
      Tag.find_by(id: params[:tag_id])
    end

    @products = Product.active.ordered.includes(:category, :tags, image_attachment: :blob)
    @products = @products.for_category(@selected_category) if @selected_category
    @products = @products.tagged_with(@selected_tag) if @selected_tag

    @cart = current_cart
  end

  # Inactive and archived products are not on sale, so they 404 like the
  # menu that leaves them out.
  def show
    @product = Product.active.includes(:category, image_attachment: :blob, photos_attachments: :blob).find(params[:id])
    @related = Product.active.ordered.for_category(@product.category).where.not(id: @product.id)
                      .includes(:category, :tags, image_attachment: :blob).limit(4)
  end
end
