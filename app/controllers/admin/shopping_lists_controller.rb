module Admin
  class ShoppingListsController < BaseController
    def show
      @order = Order.find(params[:order_id])
      authorize @order, :show?

      @price_book = Costing::PriceBook.from_settings
      @rows = Costing::ShoppingList.for_order(@order, price_book: @price_book)
    rescue *Costing::RESCUABLE => e
      redirect_to admin_order_path(@order), alert: "Não foi possível gerar a lista: #{e.message}"
    end
  end
end
