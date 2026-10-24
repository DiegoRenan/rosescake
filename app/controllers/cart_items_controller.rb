class CartItemsController < ApplicationController
  def create
    product = Product.active.find(params[:product_id])
    if (problem = weight_problem(product))
      return refuse(problem)
    end

    current_cart.add(product, params[:quantity].to_i, weight: params[:weight])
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
    current_cart.set_quantity(params[:id], quantity_within_minimum(params[:id], params[:quantity].to_i))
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
    current_cart.remove(params[:id])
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

  private

  # The product's minimum order quantity holds in the cart too: "−" stops there
  # (the trash button removes the line). Weighed lines count cakes, not units.
  def quantity_within_minimum(key, quantity)
    return quantity if quantity <= 0

    item = current_cart.items.find { |line| line.key == key.to_s }
    product = item && !item.by_weight? && Product.find_by(id: item.product_id)
    product ? [ quantity, product.min_quantity ].max : quantity
  end

  # The shop form asks for both, but the request is what reaches the cart: a
  # weight the product does not offer, or no acknowledgement that the cake may
  # come out heavier or lighter, stays out.
  def weight_problem(product)
    return unless product.by_weight?
    return "Selecione o peso de #{product.name}." unless product.weight_option?(params[:weight])

    "Confirme que está ciente da variação de peso e preço." unless params[:weight_acknowledged] == "1"
  end

  def refuse(message)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: turbo_stream.update("flash", partial: "shared/flash_alert", locals: { message: message }),
               status: :unprocessable_entity
      end
      format.html { redirect_back fallback_location: products_path, alert: message }
    end
  end
end
