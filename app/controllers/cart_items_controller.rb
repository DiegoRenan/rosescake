class CartItemsController < ApplicationController
  def create
    product = Product.active.find(params[:product_id])
    quantity = params[:quantity].to_i
    current_cart.add(product, quantity)
    save_cart

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          turbo_stream.update("cart_summary", partial: "shared/cart_summary", locals: { cart: current_cart }),
          turbo_stream.replace("cart_badge", partial: "shared/cart_badge", locals: { cart: current_cart }),
          turbo_stream.replace("cart_total", partial: "shared/cart_total", locals: { cart: current_cart })
        ]
      end
      format.html { redirect_back fallback_location: products_path }
    end
  end

  def update
    current_cart.set_quantity(params[:id].to_i, params[:quantity].to_i)
    save_cart

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          turbo_stream.update("cart_summary", partial: "shared/cart_summary", locals: { cart: current_cart }),
          turbo_stream.replace("cart_badge", partial: "shared/cart_badge", locals: { cart: current_cart }),
          turbo_stream.replace("cart_total", partial: "shared/cart_total", locals: { cart: current_cart })
        ]
      end
      format.html { redirect_back fallback_location: new_order_path }
    end
  end

  def destroy
    current_cart.remove(params[:id].to_i)
    save_cart

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          turbo_stream.remove("cart_item_#{params[:id]}"),
          turbo_stream.update("cart_summary", partial: "shared/cart_summary", locals: { cart: current_cart }),
          turbo_stream.replace("cart_badge", partial: "shared/cart_badge", locals: { cart: current_cart }),
          turbo_stream.replace("cart_total", partial: "shared/cart_total", locals: { cart: current_cart })
        ]
      end
      format.html { redirect_to new_order_path }
    end
  end
end
