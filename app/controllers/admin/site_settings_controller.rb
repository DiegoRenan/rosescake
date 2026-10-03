module Admin
  class SiteSettingsController < BaseController
    before_action :set_site_setting
    before_action :set_measure_conversions

    def edit
    end

    def update
      if @site_setting.update(site_setting_params)
        redirect_to edit_admin_site_settings_path, notice: "Configurações atualizadas com sucesso."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    private

    def set_measure_conversions
      MeasureConversion.ensure_defaults!
      positions = KitchenMeasure::CODES.each_with_index.to_h
      by_position = ->(row) { positions.fetch(row.measure, positions.size) }

      @default_conversions = MeasureConversion.defaults.sort_by(&by_position)
      @exception_conversions = MeasureConversion.exceptions.includes(:ingredient)
                                                .sort_by { |row| [ row.ingredient.name, by_position.(row) ] }
      @new_measure_conversion = MeasureConversion.new(measure: "colher_sopa", unit: "g")
    end

    def set_site_setting
      @site_setting = SiteSetting.instance
      authorize @site_setting
    end

    def site_setting_params
      params.require(:site_setting).permit(:hero_banner, :costing_method, :costing_average_count,
                                           :default_pricing_mode, :default_pricing_value)
    end
  end
end
