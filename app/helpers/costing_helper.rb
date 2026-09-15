module CostingHelper
  # A single select that offers both ingredients and recipes. The value is
  # "Type-id"; the controller matches the type against a whitelist before it is
  # ever used to look up a class.
  # `usable_only` hides recipes that cannot be added to a product's composition.
  # The validation on ProductComponent is the real guard; this just keeps the
  # picker from offering something that would be rejected.
  def component_options(selected: nil, include_recipes: true, except_recipe: nil, usable_only: false)
    groups = { "Ingredientes" => Ingredient.active.ordered.map { |i| [ i.name, "Ingredient-#{i.id}" ] } }

    if include_recipes
      recipes = Recipe.active.ordered
      recipes = recipes.usable if usable_only
      recipes = recipes.reject { |recipe| recipe == except_recipe }
      groups["Receitas"] = recipes.map { |recipe| [ "#{recipe.name} (receita)", "Recipe-#{recipe.id}" ] }
    end

    grouped_options_for_select(groups, selected)
  end

  # Maturity badge for a Recipe or Product. Deliberately not the same thing as
  # the `active` toggle next to it: this one is about whether the costing can be
  # trusted, not about whether the shop shows it.
  def status_badge(record)
    colors = case record.status
    when "complete" then "bg-green-50 text-green-700"
    when "review"   then "bg-amber-50 text-amber-700"
    else                 "bg-red-50 text-red-700"
    end

    tag.span(record.status_label, class: "px-2.5 py-1 rounded-full text-xs font-medium #{colors}")
  end

  def quantity_with_unit(quantity, unit)
    return "—" if quantity.nil?

    "#{number_with_precision(quantity, precision: 4, strip_insignificant_zeros: true)} #{unit}"
  end
end
