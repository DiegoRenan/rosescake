module Admin
  class RecipesController < BaseController
    include RecipeTrailing

    before_action :set_recipe, only: %i[show edit update destroy]

    def index
      # `?status=` comes from the dashboard attention panel and the filter tabs.
      # An unrecognised value falls back to the full list.
      @status_filter = params[:status]
      @category_filter = params[:category]

      # A busca roda sobre o escopo já filtrado, para que status, categoria e
      # termo se somem em vez de um substituir o outro.
      @search = policy_scope(Recipe)
                  .filtered_by_status(@status_filter)
                  .filtered_by_category(@category_filter)
                  .ransack(params[:q])

      @recipes = @search.result.ordered.includes(items: :component, image_attachment: :blob)

      # O termo digitado, só para a mensagem de "nada encontrado" e o botão de
      # limpar. A busca em si é toda do Ransack.
      @query = params.dig(:q, :name_unaccented_or_category_unaccented_i_cont).to_s.strip

      @categories = Recipe.categories
      @has_uncategorized = Recipe.uncategorized?

      # Um PriceBook só para a página inteira: o cache de preço unitário é por
      # instância, então compartilhá-lo evita reconsultar as compras de um
      # ingrediente usado por dez receitas.
      @price_book = Costing::PriceBook.new
    end

    # The composition screen: lines in, cost out.
    def show
      @price_book = Costing::PriceBook.new
      @items = @recipe.items.includes(:component)
      @new_item = @recipe.items.build
    end

    def new
      @recipe = Recipe.new
      authorize @recipe
    end

    def create
      @recipe = Recipe.new(recipe_params)
      authorize @recipe

      if @recipe.save
        redirect_to admin_recipe_path(@recipe), notice: "Receita criada. Adicione os ingredientes abaixo."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      # Going incomplete while products depend on this recipe needs confirmation.
      # Every other edit on the form is saved first, so nothing typed is lost on
      # the way to the confirmation screen.
      if status_change_needs_confirmation?
        @recipe.update(recipe_params.except(:status))
        redirect_to new_admin_recipe_status_change_path(@recipe, **recipe_trail.to_params) and return
      end

      if @recipe.update(recipe_params)
        redirect_to recipe_screen_path(@recipe), notice: update_notice
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      if @recipe.destroy
        redirect_to admin_recipes_path, notice: "Receita removida."
      else
        redirect_to admin_recipes_path, alert: @recipe.errors.full_messages.to_sentence
      end
    end

    private

    def set_recipe
      @recipe = Recipe.find(params[:id])
      authorize @recipe
    end

    # The show page's "Marcar como completa" sends only the status.
    def update_notice
      if recipe_params.keys == [ "status" ]
        "Receita marcada como #{@recipe.status_label.downcase}."
      else
        "Receita atualizada com sucesso."
      end
    end

    def status_change_needs_confirmation?
      recipe_params[:status] == "incomplete" &&
        !@recipe.incomplete? &&
        @recipe.affected_product_ids.any?
    end

    def recipe_params
      params.require(:recipe).permit(:name, :category_id, :yield_quantity, :yield_unit,
                                     :prep_time_minutes, :instructions, :notes, :active,
                                     :status, :image)
    end
  end
end
