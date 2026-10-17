module Admin
  # A product at another weight, scaled from what its composition weighs. A GET
  # that only calculates; the product is never touched.
  class ProductSimulationsController < BaseController
    def show
      @product = Product.find(params[:product_id])
      authorize @product, :show?

      @price_book = Costing::PriceBook.new
      @people_count = params[:people_count].presence&.to_i
      @quantity = params[:quantity]
      @dimension = liquid? ? :volume : :mass
      @unit = params[:unit].presence || (liquid? ? "l" : "kg")
      return if @quantity.blank?

      @scaling = Costing::Scaling.for_product(@product, quantity: @quantity, unit: @unit,
                                                        people_count: @people_count, price_book: @price_book)
    rescue *Costing::RESCUABLE => e
      @error = e.message
    end

    private

    # Weighed in kg or measured in litres, whichever the composition is mostly
    # made of. Asked before the headcount is known, so the per-person part
    # counts too.
    def liquid?
      return @liquid if defined?(@liquid)

      lines = @product.component_lines(@price_book)
      @liquid = Costing::YieldEstimate.new(lines.values.flatten).liquid?
    end
  end
end
