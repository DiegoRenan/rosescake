# Grava o tamanho das letras escolhido no A−/A+. Como o tema: no cookie, que
# vale para visitantes, e nas contas com sessão aberta neste navegador.
class FontSizesController < ApplicationController
  def update
    font_size = params[:font_size]
    return head :unprocessable_content unless FontSizePreference::FONT_SIZES.include?(font_size)

    cookies.permanent[:font_size] = font_size
    [ current_user, current_admin_user ].compact.each { |account| account.update!(font_size: font_size) }

    head :no_content
  end
end
