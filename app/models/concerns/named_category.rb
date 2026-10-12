# A category table that only names things: IngredientCategory, RecipeCategory.
# Its own table instead of free text, so "Laticinios" and "Laticínios" never
# become two categories.
module NamedCategory
  extend ActiveSupport::Concern

  included do
    normalizes :name, with: ->(name) { name.squish }

    validates :name, presence: true, uniqueness: { case_sensitive: false }

    scope :ordered, -> { order(:name) }
  end
end
