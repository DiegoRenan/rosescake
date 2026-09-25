# A free-text `category` column that the admin indexes group by, filter on and
# search through. Shared by Recipe and Ingredient, whose index pages work the
# same way: pills per category, a "Sem categoria" bucket and an accent-blind
# search over name and category.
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
    # Categorias já cadastradas, sem as vazias. Alimenta as pills do índice e o
    # datalist do formulário.
    scope :categories, -> { distinct.where.not(category: [ nil, "" ]).order(:category).pluck(:category) }

    # Um valor não reconhecido cai na lista inteira: um `?category=` velho na
    # barra de endereços não deve esvaziar a tela.
    scope :filtered_by_category, ->(category) {
      case category.to_s
      when ""             then all
      when BLANK_CATEGORY then where(category: [ nil, "" ])
      else                     where(category: category)
      end
    }

    ransacker :name_unaccented, formatter: UNACCENT_TERM do |parent|
      Arel::Nodes::NamedFunction.new("unaccent", [ parent.table[:name] ])
    end

    ransacker :category_unaccented, formatter: UNACCENT_TERM do |parent|
      Arel::Nodes::NamedFunction.new("unaccent", [ parent.table[:category] ])
    end
  end

  class_methods do
    def uncategorized?
      where(category: [ nil, "" ]).exists?
    end

    # Nenhuma associação é pesquisável a partir da URL.
    def ransackable_associations(auth_object = nil)
      []
    end
  end
end
