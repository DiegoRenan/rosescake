module Admin
  class SiteSettingsController < BaseController
    include MeasureConversionSettings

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

    def set_site_setting
      @site_setting = SiteSetting.instance
      authorize @site_setting
    end

    def site_setting_params
      params.require(:site_setting).permit(:hero_banner, :costing_method, :costing_average_count,
                                           :default_pricing_mode, :default_pricing_value,
                                           :whatsapp, :instagram, :facebook_url)
    end
  end
end
