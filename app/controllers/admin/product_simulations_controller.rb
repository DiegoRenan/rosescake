module Admin
  # A product at another weight, scaled from what its composition weighs. A GET
  # that only calculates; the product is never touched. Opened without a
  # measure, it starts at the weight the composition adds up to.
  class ProductSimulationsController < BaseController
    def show
      simulate
    end

    # The same simulation on a sheet of its own, without the panel around it.
    # Without a measure to print (a headcount still missing, an error) it goes
    # back to the simulation, which says what is wrong.
    def printable
      simulate
      return redirect_to(admin_product_simulation_path(@product, request.query_parameters)) unless @scaling

      render layout: "admin_print"
    end

    private

    def simulate
      @product = Product.find(params[:product_id])
      authorize @product, :show?

      @price_book = Costing::PriceBook.new
      @people_count = params[:people_count].presence&.to_i
      estimate = composition_estimate
      @dimension = (estimate ? !estimate.liquid? : !liquid?) ? :mass : :volume
      # To the gram (or ml) and in kg (or l) from a thousand on: 4036 g starts as 4,036 kg.
      start_quantity, start_unit = MeasurementUnit.readable(estimate.total.round, estimate.unit) if estimate
      @quantity = params[:quantity].presence || (QuantityInput.format(start_quantity) if estimate)
      @unit = params[:unit].presence || start_unit || (@dimension == :mass ? "kg" : "l")
      return if @quantity.blank?

      @scaling = Costing::Scaling.for_product(@product, quantity: @quantity, unit: @unit,
                                                        people_count: @people_count, price_book: @price_book)
    rescue *Costing::RESCUABLE => e
      @error = e.message
    end

    # Without a weight to start from, whether to offer g/kg or ml/l: whatever
    # the composition is mostly made of, the per-person part included.
    def liquid?
      return @liquid if defined?(@liquid)

      lines = @product.component_lines(@price_book)
      @liquid = Costing::YieldEstimate.new(lines.values.flatten).liquid?
    end

    # What the composition weighs, where the simulation starts. None while a
    # per-person composition still waits for the headcount, or when nothing in
    # it is weighed.
    def composition_estimate
      return if @product.requires_people_count? && @people_count.to_i <= 0

      estimate = @product.yield_estimate(people_count: @people_count, price_book: @price_book)
      estimate unless estimate.empty?
    end
  end
end
