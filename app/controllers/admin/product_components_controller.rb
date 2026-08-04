module Admin
  class ProductComponentsController < BaseController
    before_action :set_product

    def create
      @component = @product.components.build(product_component_params)
      authorize @component

      if @component.save
        redirect_to admin_product_path(@product), notice: "Item adicionado à composição."
      else
        redirect_to admin_product_path(@product), alert: @component.errors.full_messages.to_sentence
      end
    end

    def destroy
      @component = @product.components.find(params[:id])
      authorize @component
      @component.destroy

      redirect_to admin_product_path(@product), notice: "Item removido da composição."
    end

    private

    def set_product
      @product = Product.find(params[:product_id])
    end

    def product_component_params
      permitted = params.require(:product_component)
                        .permit(:component, :quantity, :unit, :basis, :measured_cooked, :position)
      component_type, component_id = permitted.delete(:component).to_s.split("-", 2)

      permitted.merge(
        # Never constantize whatever arrived in the request.
        component_type: ProductComponent::COMPONENT_TYPES.find { |type| type == component_type },
        component_id: component_id
      )
    end
  end
end
