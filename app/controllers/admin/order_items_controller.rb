module Admin
  # Lets an admin backfill the lines of an order created before order_items
  # existed, or add a line that is not in the public catalogue.
  class OrderItemsController < BaseController
    before_action :set_order

    def create
      product = Product.unarchived.find_by(id: params.dig(:order_item, :product_id))

      @item = @order.items.build(
        product:      product,
        product_name: product&.name,
        unit_price:   product&.price || 0,
        unit:         product&.by_weight? ? "kg" : product&.unit || "unidade",
        quantity:     params.dig(:order_item, :quantity),
        weight:       (params.dig(:order_item, :weight).presence if product&.by_weight?),
        position:     @order.items.maximum(:position).to_i + 1
      )
      authorize @item

      if @item.save
        @order.recalculate_total! if @order.manual?
        redirect_to admin_order_path(@order), notice: "Item adicionado à encomenda."
      else
        render_order_screen
      end
    end

    def destroy
      @item = @order.items.find(params[:id])
      authorize @item
      @item.destroy
      @order.recalculate_total! if @order.manual?

      redirect_to admin_order_path(@order), notice: "Item removido da encomenda."
    end

    private

    # The same screen as OrdersController#show, with the line kept as typed.
    def render_order_screen
      @new_item = @item
      @order.items.reset
      render "admin/orders/show", status: :unprocessable_entity
    end

    def set_order
      @order = Order.find(params[:order_id])
    end
  end
end
