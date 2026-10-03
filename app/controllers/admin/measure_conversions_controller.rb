module Admin
  # The household measure table lives on the settings page; every action here
  # goes back to it.
  class MeasureConversionsController < BaseController
    before_action :set_measure_conversion, only: %i[update destroy]

    def create
      @measure_conversion = MeasureConversion.new(create_params)
      authorize @measure_conversion

      if @measure_conversion.save
        redirect_to settings_path, notice: "Conversão de #{@measure_conversion.measure_label} cadastrada."
      else
        redirect_to settings_path, alert: @measure_conversion.errors.full_messages.to_sentence
      end
    end

    def update
      if @measure_conversion.update(update_params)
        redirect_to settings_path, notice: "Conversão de #{@measure_conversion.measure_label} atualizada."
      else
        redirect_to settings_path, alert: @measure_conversion.errors.full_messages.to_sentence
      end
    end

    def destroy
      if @measure_conversion.destroy
        redirect_to settings_path, notice: "Conversão de #{@measure_conversion.measure_label} removida."
      else
        redirect_to settings_path, alert: @measure_conversion.errors.full_messages.to_sentence
      end
    end

    private

    def set_measure_conversion
      @measure_conversion = MeasureConversion.find(params[:id])
      authorize @measure_conversion
    end

    def settings_path
      edit_admin_site_settings_path(anchor: "medidas-caseiras")
    end

    def create_params
      params.require(:measure_conversion).permit(:measure, :ingredient_id, :quantity, :unit)
    end

    # Which measure and ingredient a row is for never changes: that would be a
    # different row.
    def update_params
      params.require(:measure_conversion).permit(:quantity, :unit)
    end
  end
end
