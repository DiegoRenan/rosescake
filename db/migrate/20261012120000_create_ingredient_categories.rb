# Categoria de ingrediente deixa de ser texto livre e vira cadastro próprio. As
# categorias que já existiam entram como padrão, junto de qualquer outra que o
# banco já tenha, e cada ingrediente aponta para a sua pelo nome.
class CreateIngredientCategories < ActiveRecord::Migration[8.1]
  DEFAULTS = %w[Confeitaria Embalagem Hortifruti Laticínios Mercearia Proteína].freeze

  def up
    create_table :ingredient_categories do |t|
      t.string :name, null: false
      t.timestamps
    end
    add_index :ingredient_categories, "lower(name)", unique: true,
              name: "index_ingredient_categories_on_lower_name"

    values = DEFAULTS.map { |name| "(#{quote(name)}, NOW(), NOW())" }.join(", ")
    execute <<~SQL
      INSERT INTO ingredient_categories (name, created_at, updated_at) VALUES #{values}
      ON CONFLICT DO NOTHING
    SQL
    execute <<~SQL
      INSERT INTO ingredient_categories (name, created_at, updated_at)
      SELECT DISTINCT ON (lower(trim(category))) trim(category), NOW(), NOW()
      FROM ingredients
      WHERE trim(coalesce(category, '')) <> ''
      ON CONFLICT DO NOTHING
    SQL

    add_reference :ingredients, :category, foreign_key: { to_table: :ingredient_categories }
    execute <<~SQL
      UPDATE ingredients SET category_id = ingredient_categories.id
      FROM ingredient_categories
      WHERE lower(ingredient_categories.name) = lower(trim(ingredients.category))
    SQL

    remove_column :ingredients, :category
  end

  def down
    add_column :ingredients, :category, :string
    execute <<~SQL
      UPDATE ingredients SET category = ingredient_categories.name
      FROM ingredient_categories
      WHERE ingredient_categories.id = ingredients.category_id
    SQL
    remove_reference :ingredients, :category, foreign_key: { to_table: :ingredient_categories }
    drop_table :ingredient_categories
  end

  private

  def quote(value)
    connection.quote(value)
  end
end
