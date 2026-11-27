# The "você está em" bar of the admin's product and recipe screens. A crumb is
# [label, path, kind]: no path for the current screen, and the kind ("produto",
# "receita") tells apart records that the names alone do not. `action` names a
# screen reached from the record ("Editar"), which then links back to it.
module BreadcrumbsHelper
  def product_breadcrumbs(product, action: nil)
    crumbs = [ [ "Produtos", admin_products_path ] ]
    crumbs << [ "Arquivados", archived_admin_products_path ] if product.archived?
    # The name as saved: a form re-rendered with errors may hold a blank one.
    crumbs << [ product.name_in_database, (admin_product_path(product) if action), "produto" ]
    crumbs << [ action, nil ] if action
    crumbs
  end

  # Walks the RecipeTrail: from a product's composition it starts at Produtos,
  # otherwise at Receitas. A trail that no longer holds starts over at Receitas,
  # the same place "Voltar" would go.
  def recipe_breadcrumbs(recipe, trail, action: nil)
    screens = trail.screens || []
    crumbs = screens.first&.first.is_a?(Product) ? [ [ "Produtos", admin_products_path ] ] : [ [ "Receitas", admin_recipes_path ] ]
    screens.each do |record, trail_before|
      crumbs << if record.is_a?(Product)
        [ record.name, admin_product_path(record), "produto" ]
      else
        [ record.name, admin_recipe_path(record, **trail_before.to_params), "receita" ]
      end
    end
    crumbs << [ recipe.name_in_database, (admin_recipe_path(recipe, **trail.to_params) if action), "receita" ]
    crumbs << [ action, nil ] if action
    crumbs
  end
end
