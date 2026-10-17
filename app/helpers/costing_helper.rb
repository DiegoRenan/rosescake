module CostingHelper
  # A single select that offers both ingredients and recipes. The value is
  # "Type-id"; the controller matches the type against a whitelist before it is
  # ever used to look up a class.
  # `usable_only` hides recipes that cannot be added to a product's composition.
  # The validation on ProductComponent is the real guard; this just keeps the
  # picker from offering something that would be rejected.
  #
  # Each option carries the unit its item is measured in (and, for an
  # ingredient in mass or volume, that household measures apply), which the
  # unit-select controller uses to narrow the unit select next to it.
  def component_options(selected: nil, include_recipes: true, except_recipe: nil, usable_only: false)
    groups = { "Ingredientes" => Ingredient.active.ordered.map { |i| [ i.name, "Ingredient-#{i.id}", unit_data(i) ] } }

    if include_recipes
      recipes = Recipe.active.ordered
      recipes = recipes.usable if usable_only
      recipes = recipes.reject { |recipe| recipe == except_recipe }
      groups["Receitas"] = recipes.map { |recipe| [ "#{recipe.name} (receita)", "Recipe-#{recipe.id}", unit_data(recipe) ] }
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

  # Flattens the dashboard's `{ Model => { status => count } }` into rows ready
  # to render: one per model/status pair that actually has records, most urgent
  # first, each pointing at the matching filtered index.
  def attention_rows(counts_by_model)
    counts_by_model.flat_map do |model, counts|
      CostingStatus::ATTENTION_STATUSES.filter_map do |status|
        count = counts[status].to_i
        next if count.zero?

        {
          label: t("costs.#{model.name.underscore}.attention.#{status}", count: count),
          status: status,
          path: attention_path_for(model, status)
        }
      end
    end
  end

  # Recipe and Product are the only two models the panel counts; anything else
  # would need its own filtered index before it could appear there.
  def attention_path_for(model, status)
    case model.name
    when "Product" then admin_products_path(status: status)
    when "Recipe"  then admin_recipes_path(status: status)
    else raise ArgumentError, "no filtered index for #{model.name}"
    end
  end

  def quantity_with_unit(quantity, unit)
    return "—" if quantity.nil?

    label = KitchenMeasure.exists?(unit) ? KitchenMeasure.name_for(unit, quantity) : MeasurementUnit.name_for(unit, quantity)
    "#{number_with_precision(quantity, precision: 4, strip_insignificant_zeros: true)} #{label}"
  end

  # The simulation's amounts: in g under a kilo and kg from there on (ml/l
  # alike), to three decimals, where the scaled 0,83333 kg only gets in the way.
  def rounded_quantity_with_unit(quantity, unit)
    quantity, unit = MeasurementUnit.readable(quantity, unit)
    quantity_with_unit(quantity.round(3), unit)
  end

  # "≈ 850 g" under a kilo (or litre), "≈ 1,58 kg" from there on.
  def approximate_amount(quantity, unit)
    big_unit = unit == "ml" ? "l" : "kg"
    if quantity >= 1000
      amount = number_with_precision(quantity / 1000, precision: 2, strip_insignificant_zeros: true)
      "≈ #{amount} #{big_unit}"
    else
      "≈ #{number_with_precision(quantity, precision: 0)} #{unit}"
    end
  end

  # What a line written in a household measure stands for, from the conversion
  # table ("≈ 24 g"); nil for a line already in a standard unit.
  def measure_equivalent(item, conversions = MeasureConversion::Table.load)
    return unless KitchenMeasure.exists?(item.unit) && item.component.is_a?(Ingredient)

    quantity, unit = conversions.resolve(item.quantity, measure: item.unit, ingredient: item.component)
    "≈ #{quantity_with_unit(quantity, unit)}"
  end

  # Units a recipe line can be written in: the standard ones and, for
  # ingredients, the household measures from the conversion table.
  # Every unit, each tagged with its dimension, so the unit-select controller
  # can keep only the ones that fit the chosen item. Without JavaScript the
  # whole list shows and the model validation still rejects a wrong pick.
  # `measures` adds the household measures, which only recipe items accept.
  def unit_options(selected = nil, measures: false)
    units = MeasurementUnit::ALL.map { |unit| [ unit.label, unit.code, { data: { dimension: unit.dimension } } ] }
    return options_for_select(units, selected) unless measures

    kitchen = KitchenMeasure::ALL.map { |measure| [ measure.label, measure.code, { data: { dimension: "kitchen" } } ] }
    grouped_options_for_select({ "Unidades" => units, "Medidas caseiras" => kitchen }, selected)
  end

  # Units an existing line can switch to: its component's dimension only, plus
  # the household measures when the component is an ingredient that takes them.
  def item_unit_options(item)
    unit = RecipeItem.native_unit_for(item.component)
    units = MeasurementUnit.options_compatible_with(unit)
    return options_for_select(units, item.unit) unless unit_data(item.component).dig(:data, :measures)

    kitchen = KitchenMeasure::ALL.map { |measure| [ measure.label, measure.code ] }
    grouped_options_for_select({ "Unidades" => units, "Medidas caseiras" => kitchen }, item.unit)
  end

  # The data an item's option needs for the unit-select controller: its native
  # unit, and whether a household measure can be converted for it.
  def unit_data(component)
    unit = RecipeItem.native_unit_for(component)
    { data: { unit: unit, measures: component.is_a?(Ingredient) && KitchenMeasure.convertible_to?(unit) } }
  end
end
