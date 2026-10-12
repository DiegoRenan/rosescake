# Tamanho das letras guardado na conta (cliente ou equipe), do padrão ao maior.
# `nil` quer dizer que a pessoa ainda não escolheu.
module FontSizePreference
  extend ActiveSupport::Concern

  FONT_SIZES = %w[normal large larger largest].freeze

  included do
    validates :font_size, inclusion: { in: FONT_SIZES }, allow_nil: true
  end
end
