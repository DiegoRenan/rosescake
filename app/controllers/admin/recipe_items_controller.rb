module Admin
  class RecipeItemsController < BaseController
    include RecipeTrailing

    before_action :set_recipe

    # A line in a household measure the ingredient has no conversion for stays
    # on the recipe screen asking how much one measure of it is; the answer
    # comes back here with the same line and both are saved together.
    def create
      @item = @recipe.items.build(recipe_item_params)
      authorize @item
      @conversion = build_conversion if params.key?(:measure_conversion)

      if save_item
        redirect_to recipe_screen_path(@recipe), notice: created_notice
      else
        render_recipe_screen
      end
    end

    # The quantity cell turns into a small form inside its own Turbo Frame; the
    # whole recipe screen is rendered so a direct visit works too.
    def edit
      @item = @recipe.items.find(params[:id])
      authorize @item

      render_recipe_screen(editing: @item, status: :ok)
    end

    # Saving reloads the whole page (the form targets _top): the line's cost,
    # the total and the cost per yield all change with the quantity.
    def update
      @item = @recipe.items.find(params[:id])
      authorize @item

      if @item.update(recipe_item_update_params)
        redirect_to recipe_screen_path(@recipe), notice: "Quantidade de #{@item.component_name} atualizada."
      else
        render_recipe_screen(editing: @item)
      end
    end

    def destroy
      @item = @recipe.items.find(params[:id])
      authorize @item
      @item.destroy

      redirect_to recipe_screen_path(@recipe), notice: "Item removido da receita."
    end

    private

    # Only when the line really lacks a conversion: a resubmitted answer for an
    # ingredient that got one meanwhile just saves the line.
    def build_conversion
      return if @item.valid? || !@item.needs_conversion?

      @item.missing_conversion.tap do |conversion|
        conversion.assign_attributes(conversion_params)
        authorize conversion
      end
    end

    def save_item
      return @item.save unless @conversion

      RecipeItem.transaction do
        (@conversion.save && @item.save) || raise(ActiveRecord::Rollback)
      end
    end

    def created_notice
      return "Item adicionado à receita." unless @conversion

      "Item adicionado. 1 #{@conversion.measure_label.downcase} de #{@item.component_name} = " \
        "#{helpers.quantity_with_unit(@conversion.quantity, @conversion.unit)}, salvo para as próximas receitas."
    end

    # The same screen as RecipesController#show, with the line kept as typed:
    # either asking for the missing conversion or showing what is wrong with it.
    # `editing` is an existing line whose quantity cell shows the edit form.
    def render_recipe_screen(editing: nil, status: :unprocessable_entity)
      if editing
        @editing_item = editing
        @new_item = RecipeItem.new(recipe: @recipe)
      else
        if @conversion&.errors&.any? || @item.needs_conversion?
          @conversion_prompt = @conversion || @item.missing_conversion
        end
        @new_item = @item
      end
      @recipe.items.reset
      @items = @recipe.items.includes(:component)
      @price_book = Costing::PriceBook.new
      render "admin/recipes/show", status: status
    end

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

    # Only the amount: swapping the component is removing the line and adding
    # another.
    def recipe_item_update_params
      params.require(:recipe_item).permit(:quantity, :unit)
    end

    # Which measure and ingredient come from the line itself, never the request.
    def conversion_params
      params.require(:measure_conversion).permit(:quantity, :unit)
    end
  end
end
