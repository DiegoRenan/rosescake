# Tema da interface guardado na conta (cliente ou equipe). `nil` quer dizer
# que a pessoa ainda não escolheu.
module ThemePreference
  extend ActiveSupport::Concern

  THEMES = %w[light dark].freeze

  included do
    validates :theme, inclusion: { in: THEMES }, allow_nil: true
  end
end
