# Agrupa as receitas no índice admin (pills, grupos, busca).
class RecipeCategory < ApplicationRecord
  include NamedCategory

  # Apagar a categoria deixaria as receitas "Sem categoria" sem aviso.
  has_many :recipes, foreign_key: :category_id, inverse_of: :category, dependent: :restrict_with_error
end
