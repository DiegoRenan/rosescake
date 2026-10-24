module Admin
  class OrdersController < BaseController
    before_action :set_order, only: %i[show update]

    def index
      # `?status=` comes from the dashboard ("pendentes"). An unrecognised value
      # falls back to the full list.
      @status_filter = params[:status].presence_in(Order::STATUSES)
      @orders = policy_scope(Order).includes(:user).recent
      @orders = @orders.where(status: @status_filter) if @status_filter
      # `?undated=1` comes from the calendar's "sem data do evento" notice.
      @undated = params[:undated].present?
      @orders = @orders.undated_open if @undated
    end

    def show
    end

    # An order entered by hand, from the calendar's "+" on a day (`?event_date=`)
    # or from the orders list. Its items are added on the order's own page.
    def new
      @order = Order.new(event_date: date_param, status: "confirmed")
      authorize @order
    end

    def create
      settings = SiteSetting.instance
      @order = Order.new(manual_order_params.merge(pricing_mode: settings.default_pricing_mode,
                                                   pricing_value: settings.default_pricing_value))
      authorize @order
      build_items
      @order.total = @order.items.sum(&:subtotal) if @order.items.any?

      if @order.save
        redirect_to admin_order_path(@order),
                    notice: @order.items.any? ? "Encomenda criada." : "Encomenda criada. Agora adicione os itens."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def update
      if @order.update(order_params)
        redirect_to admin_order_path(@order), notice: "Status da encomenda atualizado."
      else
        render :show, status: :unprocessable_entity
      end
    end

    private

    def set_order
      @order = Order.find(params[:id])
      authorize @order
    end

    def order_params
      params.require(:order).permit(:status)
    end

    def manual_order_params
      params.require(:order).permit(:customer_name, :customer_phone, :event_date, :status, :message,
                                    *Order::DELIVERY_ATTRIBUTES)
    end

    # The product lines of the form (`items[0][product_id]` …): name, price and
    # unit are snapshotted from the product, as in Admin::OrderItemsController.
    # Lines with no product are the empty row and are skipped.
    def build_items
      lines = params.fetch(:items, {}).values.select { |line| line[:product_id].present? }
      products = Product.unarchived.where(id: lines.map { |line| line[:product_id] }).index_by { |product| product.id.to_s }

      lines.each_with_index do |line, position|
        product = products[line[:product_id].to_s]
        next unless product

        @order.items.build(product: product, product_name: product.name, unit_price: product.price,
                           unit: product.by_weight? ? "kg" : product.unit || "unidade",
                           quantity: line[:quantity], weight: (line[:weight].presence if product.by_weight?),
                           position: position)
      end
    end

    # "2026-10-24", as the calendar sends it; anything else leaves it blank.
    def date_param
      Date.strptime(params[:event_date].to_s, "%Y-%m-%d")
    rescue Date::Error
      nil
    end
  end
end
