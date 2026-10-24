module Admin
  # The household measure table lives on the settings page; every action here
  # goes back to it.
  class MeasureConversionsController < BaseController
    include MeasureConversionSettings

    before_action :set_measure_conversion, only: %i[update destroy]

    def create
      @measure_conversion = MeasureConversion.new(create_params)
      authorize @measure_conversion

      if @measure_conversion.save
        redirect_to settings_path, notice: "Conversão de #{@measure_conversion.measure_label} cadastrada."
      else
        render_settings(new_conversion: @measure_conversion)
      end
    end

    def update
      if @measure_conversion.update(update_params)
        redirect_to settings_path, notice: "Conversão de #{@measure_conversion.measure_label} atualizada."
      else
        render_settings(edited: @measure_conversion)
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

    # The settings page, with the row that did not save kept as typed. Nothing
    # was typed into a removal, so destroy still redirects with the reason.
    def render_settings(**rows)
      @site_setting = SiteSetting.instance
      @section = "medidas-caseiras"
      set_measure_conversions(**rows)
      render "admin/site_settings/edit", status: :unprocessable_entity
    end

    def settings_path
      admin_site_settings_section_path("medidas-caseiras")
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
