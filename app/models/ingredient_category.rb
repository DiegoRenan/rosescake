# Agrupa os ingredientes no índice admin (pills, grupos, busca). Cadastro
# próprio em vez de texto livre, para "Laticinios" e "Laticínios" não virarem
# duas categorias.
class IngredientCategory < ApplicationRecord
  # Apagar a categoria deixaria os ingredientes "Sem categoria" sem aviso.
  has_many :ingredients, foreign_key: :category_id, inverse_of: :category, dependent: :restrict_with_error

  normalizes :name, with: ->(name) { name.squish }

  validates :name, presence: true, uniqueness: { case_sensitive: false }

  scope :ordered, -> { order(:name) }
end
