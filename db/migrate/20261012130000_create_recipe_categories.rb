# Categoria de receita deixa de ser texto livre e vira cadastro próprio. As
# categorias que já existiam entram como padrão, junto de qualquer outra que o
# banco já tenha, e cada receita aponta para a sua pelo nome.
class CreateRecipeCategories < ActiveRecord::Migration[8.1]
  DEFAULTS = [ "Calda", "Cobertura", "Massa Base", "Montagem", "Recheio" ].freeze

  def up
    create_table :recipe_categories do |t|
      t.string :name, null: false
      t.timestamps
    end
    add_index :recipe_categories, "lower(name)", unique: true,
              name: "index_recipe_categories_on_lower_name"

    values = DEFAULTS.map { |name| "(#{quote(name)}, NOW(), NOW())" }.join(", ")
    execute <<~SQL
      INSERT INTO recipe_categories (name, created_at, updated_at) VALUES #{values}
      ON CONFLICT DO NOTHING
    SQL
    execute <<~SQL
      INSERT INTO recipe_categories (name, created_at, updated_at)
      SELECT DISTINCT ON (lower(trim(category))) trim(category), NOW(), NOW()
      FROM recipes
      WHERE trim(coalesce(category, '')) <> ''
      ON CONFLICT DO NOTHING
    SQL

    add_reference :recipes, :category, foreign_key: { to_table: :recipe_categories }
    execute <<~SQL
      UPDATE recipes SET category_id = recipe_categories.id
      FROM recipe_categories
      WHERE lower(recipe_categories.name) = lower(trim(recipes.category))
    SQL

    remove_column :recipes, :category
  end

  def down
    add_column :recipes, :category, :string
    execute <<~SQL
      UPDATE recipes SET category = recipe_categories.name
      FROM recipe_categories
      WHERE recipe_categories.id = recipes.category_id
    SQL
    remove_reference :recipes, :category, foreign_key: { to_table: :recipe_categories }
    drop_table :recipe_categories
  end

  private

  def quote(value)
    connection.quote(value)
  end
end
