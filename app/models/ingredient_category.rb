# Agrupa os ingredientes no índice admin (pills, grupos, busca).
class IngredientCategory < ApplicationRecord
  include NamedCategory

  # Apagar a categoria deixaria os ingredientes "Sem categoria" sem aviso.
  has_many :ingredients, foreign_key: :category_id, inverse_of: :category, dependent: :restrict_with_error
end
