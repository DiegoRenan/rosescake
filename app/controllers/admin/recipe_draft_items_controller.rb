module Admin
  # Puts an ingredient in the draft, or takes it out, without leaving the page:
  # the Turbo Stream swaps the draft panel and the ingredient's button on the
  # ingredients page, and drops the line on the review screen. A target that is
  # not on the current page is simply ignored, so one response serves both.
  class RecipeDraftItemsController < BaseController
    include RecipeDrafting

    def create
      authorize Recipe, :create?
      ingredient = Ingredient.active.find(params[:ingredient_id])
      recipe_draft.add(ingredient)
      save_recipe_draft

      respond_with_draft(ingredient)
    end

    def destroy
      authorize Recipe, :create?
      recipe_draft.remove(params[:id])
      save_recipe_draft

      respond_with_draft(Ingredient.find_by(id: params[:id]), removed_id: params[:id])
    end

    private

    def respond_with_draft(ingredient, removed_id: nil)
      respond_to do |format|
        format.turbo_stream do
          streams = [ turbo_stream.replace("recipe_draft", partial: "admin/recipe_drafts/panel") ]
          streams << turbo_stream.replace(helpers.dom_id(ingredient, :recipe_draft),
                                          partial: "admin/recipe_drafts/toggle", locals: { ingredient: ingredient }) if ingredient
          streams << turbo_stream.remove("recipe_draft_line_#{removed_id.to_i}") if removed_id
          render turbo_stream: streams
        end
        format.html { redirect_back fallback_location: admin_ingredients_path }
      end
    end
  end
end
