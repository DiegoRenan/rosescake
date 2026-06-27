module Admin
  class SiteSettingsController < BaseController
    before_action :set_site_setting

    def edit
    end

    def update
      if @site_setting.update(site_setting_params)
        redirect_to edit_admin_site_settings_path, notice: "Banner atualizado com sucesso."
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
      params.require(:site_setting).permit(:hero_banner)
    end
  end
end
