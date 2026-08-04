module Admin
  class RecipeItemsController < BaseController
    before_action :set_recipe

    def create
      @item = @recipe.items.build(recipe_item_params)
      authorize @item

      if @item.save
        redirect_to admin_recipe_path(@recipe), notice: "Item adicionado à receita."
      else
        redirect_to admin_recipe_path(@recipe), alert: @item.errors.full_messages.to_sentence
      end
    end

    def destroy
      @item = @recipe.items.find(params[:id])
      authorize @item
      @item.destroy

      redirect_to admin_recipe_path(@recipe), notice: "Item removido da receita."
    end

    private

    def set_recipe
      @recipe = Recipe.find(params[:recipe_id])
    end

    def recipe_item_params
      permitted = params.require(:recipe_item).permit(:component, :quantity, :unit, :measured_cooked, :position)
      component_type, component_id = permitted.delete(:component).to_s.split("-", 2)

      permitted.merge(
        # Never constantize whatever arrived in the request: only these two
        # classes can be a component.
        component_type: RecipeItem::COMPONENT_TYPES.find { |type| type == component_type },
        component_id: component_id
      )
    end
  end
end
