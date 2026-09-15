module Admin
  # Marking a recipe incomplete is the one status change with a blast radius:
  # products already built from that recipe keep it, but their own costing can
  # no longer be trusted. So the admin sees those products first and confirms.
  class RecipeStatusChangesController < BaseController
    before_action :set_recipe

    def new
      @affected_products = affected_products
    end

    def create
      moved = 0

      Recipe.transaction do
        @recipe.update!(status: "incomplete")
        # Only complete -> review. A product already in review or incomplete is
        # left alone: it is no worse off than it was.
        moved = @recipe.parent_products.complete.update_all(status: "review", updated_at: Time.current)
      end

      redirect_to admin_recipe_path(@recipe), notice: confirmation_notice(moved)
    end

    private

    def set_recipe
      @recipe = Recipe.find(params[:recipe_id])
      authorize @recipe, :update?
    end

    def affected_products
      @recipe.parent_products.includes(:category).order(:position, :name)
    end

    def confirmation_notice(moved)
      return "Receita marcada como incompleta." if moved.zero?

      produtos = moved == 1 ? "1 produto passou" : "#{moved} produtos passaram"
      "Receita marcada como incompleta. #{produtos} para revisão."
    end
  end
end
