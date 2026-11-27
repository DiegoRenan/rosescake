# A table that only names things: IngredientCategory, RecipeCategory and Tag.
# Its own table instead of free text, so "Laticinios" and "laticinios " never
# become two records.
module NamedCategory
  extend ActiveSupport::Concern

  included do
    normalizes :name, with: ->(name) { name.squish }

    validates :name, presence: true, uniqueness: { case_sensitive: false }

    scope :ordered, -> { order(:name) }
  end
end
