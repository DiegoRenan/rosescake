module Admin
  class RecipeItemsController < BaseController
    before_action :set_recipe

    # A line in a household measure the ingredient has no conversion for stays
    # on the recipe screen asking how much one measure of it is; the answer
    # comes back here with the same line and both are saved together.
    def create
      @item = @recipe.items.build(recipe_item_params)
      authorize @item
      @conversion = build_conversion if params.key?(:measure_conversion)

      if save_item
        redirect_to admin_recipe_path(@recipe), notice: created_notice
      elsif @conversion&.errors&.any? || @item.needs_conversion?
        render_conversion_prompt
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

    # The same screen as RecipesController#show, with the line kept as typed.
    def render_conversion_prompt
      @conversion_prompt = @conversion || @item.missing_conversion
      @new_item = @item
      @recipe.items.reset
      @items = @recipe.items.includes(:component)
      @price_book = Costing::PriceBook.new
      render "admin/recipes/show", status: :unprocessable_entity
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

    # Which measure and ingredient come from the line itself, never the request.
    def conversion_params
      params.require(:measure_conversion).permit(:quantity, :unit)
    end
  end
end
