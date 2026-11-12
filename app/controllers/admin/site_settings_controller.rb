module Admin
  class SiteSettingsController < BaseController
    include MeasureConversionSettings

    before_action :set_site_setting
    before_action :set_section
    before_action :set_measure_conversions, if: -> { @section == "medidas-caseiras" }

    def edit
    end

    def update
      # Ticked "Remover logo" and no new file picked to replace it. The form may
      # send no `site_setting` at all then (an empty file field is dropped).
      remove_logo = params[:remove_logo] == "1" && !params.dig(:site_setting, :logo)
      if remove_logo || @site_setting.update(site_setting_params)
        @site_setting.logo.purge_later if remove_logo
        redirect_to (@section ? admin_site_settings_section_path(@section) : edit_admin_site_settings_path),
                    notice: "Configurações atualizadas com sucesso."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    private

    def set_site_setting
      @site_setting = SiteSetting.instance
      authorize @site_setting
    end

    # nil is the page with the cards; the forms post back the section they are in.
    def set_section
      section = params[:section].to_s
      @section = section if section.in?(%w[logo banner contato custos medidas-caseiras])
    end

    def site_setting_params
      params.require(:site_setting).permit(:hero_banner, :logo, :costing_method, :costing_average_count,
                                           :default_pricing_mode, :default_pricing_value,
                                           :whatsapp, :instagram, :facebook_url)
    end
  end
end
