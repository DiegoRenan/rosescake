# A `belongs_to :category` (a NamedCategory table) that the admin indexes group
# by, filter on and search through. Shared by Recipe and Ingredient, whose index
# pages work the same way: pills per category, a "Sem categoria" bucket and an
# accent-blind search over name and category name. The category is optional.
# Filter and search reach the category table through subqueries, so they compose
# with any scope; only `ordered` joins it.
module SearchableByCategory
  extend ActiveSupport::Concern

  # `nil` não dá para filtrar por igualdade numa URL, então esta sentinela
  # representa "Sem categoria" em `?category=`.
  BLANK_CATEGORY = "sem-categoria".freeze

  # A busca ignora acento: a cozinha digita "pao de lo" e espera achar
  # "Pão de Ló". `unaccent` normaliza a coluna e o `formatter` normaliza o termo
  # digitado — os dois lados, senão o termo *com* acento deixa de casar.
  UNACCENT_TERM = ->(value) { ActiveSupport::Inflector.transliterate(value.to_s) }

  included do
    delegate :name, to: :category, prefix: true, allow_nil: true

    # Por categoria e depois por nome, "Sem categoria" por último.
    scope :ordered, -> {
      left_joins(:category).order(category_class.arel_table[:name].asc.nulls_last, arel_table[:name].asc)
    }

    # Categorias em uso, por nome. Alimenta as pills do índice.
    scope :categories, -> { category_class.where(id: select(:category_id)).ordered.pluck(:name) }

    # Um valor não reconhecido cai na lista inteira: um `?category=` velho na
    # barra de endereços não deve esvaziar a tela.
    scope :filtered_by_category, ->(category) {
      case category.to_s
      when ""             then all
      when BLANK_CATEGORY then where(category_id: nil)
      else                     where(category_id: category_class.where(name: category).select(:id))
      end
    }

    ransacker :name_unaccented, formatter: UNACCENT_TERM do |parent|
      Arel::Nodes::NamedFunction.new("unaccent", [ parent.table[:name] ])
    end

    # unaccent((SELECT name FROM <categorias> WHERE id = <tabela>.category_id))
    ransacker :category_unaccented, formatter: UNACCENT_TERM do |parent|
      categories = category_class.arel_table
      name = categories.project(categories[:name]).where(categories[:id].eq(parent.table[:category_id]))
      Arel::Nodes::NamedFunction.new("unaccent", [ name ])
    end
  end

  class_methods do
    def uncategorized?
      where(category_id: nil).exists?
    end

    def category_class
      reflect_on_association(:category).klass
    end

    # Nenhuma associação é pesquisável a partir da URL.
    def ransackable_associations(auth_object = nil)
      []
    end
  end
end
