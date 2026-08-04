module Admin
  class CostCalculationsController < BaseController
    before_action :set_order

    def create
      # These three drive the calculation, so they are saved before it runs.
      unless @order.update(cost_settings_params)
        return redirect_to admin_order_path(@order), alert: @order.errors.full_messages.to_sentence
      end

      Costing::OrderCost.call(@order)
      redirect_to admin_order_path(@order), notice: "Custos calculados."
    rescue *Costing::RESCUABLE => e
      redirect_to admin_order_path(@order), alert: "Não foi possível calcular: #{e.message}"
    end

    private

    # There is no CostCalculation record: this authorizes changing the order.
    def set_order
      @order = Order.find(params[:order_id])
      authorize @order, :update?
    end

    def cost_settings_params
      params.require(:order).permit(:people_count, :pricing_mode, :pricing_value)
    end
  end
end
