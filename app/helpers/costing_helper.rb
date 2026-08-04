module CostingHelper
  # A single select that offers both ingredients and recipes. The value is
  # "Type-id"; the controller matches the type against a whitelist before it is
  # ever used to look up a class.
  def component_options(selected: nil, include_recipes: true, except_recipe: nil)
    groups = { "Ingredientes" => Ingredient.active.ordered.map { |i| [ i.name, "Ingredient-#{i.id}" ] } }

    if include_recipes
      recipes = Recipe.active.ordered.reject { |recipe| recipe == except_recipe }
      groups["Receitas"] = recipes.map { |recipe| [ "#{recipe.name} (receita)", "Recipe-#{recipe.id}" ] }
    end

    grouped_options_for_select(groups, selected)
  end

  def quantity_with_unit(quantity, unit)
    return "—" if quantity.nil?

    "#{number_with_precision(quantity, precision: 4, strip_insignificant_zeros: true)} #{unit}"
  end
end
