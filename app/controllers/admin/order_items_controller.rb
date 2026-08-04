module Admin
  # Lets an admin backfill the lines of an order created before order_items
  # existed, or add a line that is not in the public catalogue.
  class OrderItemsController < BaseController
    before_action :set_order

    def create
      product = Product.find_by(id: params.dig(:order_item, :product_id))

      @item = @order.items.build(
        product:      product,
        product_name: product&.name,
        unit_price:   product&.price || 0,
        unit:         product&.unit || "unidade",
        quantity:     params.dig(:order_item, :quantity),
        position:     @order.items.maximum(:position).to_i + 1
      )
      authorize @item

      if @item.save
        redirect_to admin_order_path(@order), notice: "Item adicionado à encomenda."
      else
        redirect_to admin_order_path(@order), alert: @item.errors.full_messages.to_sentence
      end
    end

    def destroy
      @item = @order.items.find(params[:id])
      authorize @item
      @item.destroy

      redirect_to admin_order_path(@order), notice: "Item removido da encomenda."
    end

    private

    def set_order
      @order = Order.find(params[:order_id])
    end
  end
end
