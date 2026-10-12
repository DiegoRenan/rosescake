# A category that the admin indexes group by, filter on and search through.
# Shared by Recipe and Ingredient, whose index pages work the same way: pills per
# category, a "Sem categoria" bucket and an accent-blind search over name and
# category. Recipe keeps it as a free-text `category` column; a model whose
# category lives in another table overrides `category_attribute` and
# `with_category` to point at that table and join it.
module SearchableByCategory
  extend ActiveSupport::Concern

  # `nil`/"" não dá para filtrar por igualdade numa URL, então esta sentinela
  # representa "Sem categoria" em `?category=`.
  BLANK_CATEGORY = "sem-categoria".freeze

  # A busca ignora acento: a cozinha digita "pao de lo" e espera achar
  # "Pão de Ló". `unaccent` normaliza a coluna e o `formatter` normaliza o termo
  # digitado — os dois lados, senão o termo *com* acento deixa de casar.
  UNACCENT_TERM = ->(value) { ActiveSupport::Inflector.transliterate(value.to_s) }

  included do
    # Categorias em uso, sem as vazias. Alimenta as pills do índice (e o
    # datalist do formulário de receitas).
    scope :categories, -> {
      with_category.where(category_attribute.not_eq(nil)).where(category_attribute.not_eq(""))
                   .distinct.order(category_attribute).pluck(category_attribute)
    }

    # Um valor não reconhecido cai na lista inteira: um `?category=` velho na
    # barra de endereços não deve esvaziar a tela.
    scope :filtered_by_category, ->(category) {
      case category.to_s
      when ""             then with_category
      when BLANK_CATEGORY then with_category.where(blank_category)
      else                     with_category.where(category_attribute.eq(category))
      end
    }

    ransacker :name_unaccented, formatter: UNACCENT_TERM do |parent|
      Arel::Nodes::NamedFunction.new("unaccent", [ parent.table[:name] ])
    end

    # O índice busca sobre `filtered_by_category`, que já traz o join quando a
    # categoria está em outra tabela.
    ransacker :category_unaccented, formatter: UNACCENT_TERM do
      Arel::Nodes::NamedFunction.new("unaccent", [ category_attribute ])
    end
  end

  class_methods do
    def uncategorized?
      with_category.where(blank_category).exists?
    end

    def category_attribute
      arel_table[:category]
    end

    def with_category
      all
    end

    def blank_category
      category_attribute.eq(nil).or(category_attribute.eq(""))
    end

    # Nenhuma associação é pesquisável a partir da URL.
    def ransackable_associations(auth_object = nil)
      []
    end
  end
end
