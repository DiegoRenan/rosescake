module Admin
  class OrdersController < BaseController
    before_action :set_order, only: %i[show update]

    def index
      # `?status=` comes from the dashboard ("pendentes"). An unrecognised value
      # falls back to the full list.
      @status_filter = params[:status].presence_in(Order::STATUSES)
      @orders = policy_scope(Order).includes(:user).recent
      @orders = @orders.where(status: @status_filter) if @status_filter
    end

    def show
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
  end
end
