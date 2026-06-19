class SiteSettingsController < ApplicationController
  def edit
    @site_setting = SiteSetting.instance
  end

  def update
    @site_setting = SiteSetting.instance

    if @site_setting.update(site_setting_params)
      redirect_to edit_site_settings_path, notice: "Banner atualizado com sucesso."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def site_setting_params
    params.require(:site_setting).permit(:hero_banner)
  end
end
