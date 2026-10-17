module Admin
  # The review screen's "Concluir receita": the recipe and all its lines are
  # saved together (a new recipe autosaves the items built on it), or nothing
  # is and the screen comes back with what was typed and the reason per line.
  class RecipeDraftCompletionsController < BaseController
    include RecipeDrafting

    def create
      authorize Recipe, :create?
      @recipe = Recipe.new(recipe_params)
      @lines = build_lines

      # The review form is the truth: lines removed there leave the draft too.
      recipe_draft.keep(@lines.map(&:component_id))
      save_recipe_draft

      if @lines.empty?
        redirect_to admin_ingredients_path, alert: "Adicione ao menos um ingrediente antes de concluir a receita."
      elsif @recipe.save
        recipe_draft.discard
        save_recipe_draft
        redirect_to admin_recipe_path(@recipe),
                    notice: "Receita #{@recipe.name} criada com #{helpers.pluralize(@lines.size, 'ingrediente')}."
      else
        render "admin/recipe_drafts/show", status: :unprocessable_entity
      end
    end

    private

    # In the order the form sent them, which is the order they were picked.
    def build_lines
      submitted = params.fetch(:lines, {})
      ingredients = Ingredient.active.where(id: submitted.keys).index_by(&:id)

      submitted.keys.filter_map.with_index do |id, position|
        next unless (ingredient = ingredients[id.to_i])

        attributes = submitted.require(id).permit(:quantity, :unit, :measured_cooked)
        @recipe.items.build(attributes.merge(component: ingredient, position: position))
      end
    end

    def recipe_params
      params.require(:recipe).permit(:name, :category_id, :yield_quantity, :yield_unit)
    end
  end
end
