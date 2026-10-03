module Admin
  class PurchasesController < BaseController
    before_action :set_purchase, only: %i[edit update destroy]

    def index
      @purchases = policy_scope(Purchase).includes(:ingredient).recent
      @ingredient = Ingredient.find_by(id: params[:ingredient_id])
      @purchases = @purchases.for_ingredient(@ingredient) if @ingredient
    end

    # "Salvar e lançar outra" comes back here with the receipt's date and
    # supplier, so only the next line has to be typed.
    def new
      @purchase = Purchase.new(ingredient_id: params[:ingredient_id], supplier: params[:supplier],
                               purchased_on: params[:purchased_on].presence || Date.current)
      # Coming from an ingredient's page, start at the unit it is measured in.
      @purchase.unit = @purchase.ingredient&.base_unit
      authorize @purchase
    end

    def create
      @purchase = Purchase.new(purchase_params)
      authorize @purchase

      if @purchase.save && params[:another]
        redirect_to new_admin_purchase_path(purchased_on: @purchase.purchased_on, supplier: @purchase.supplier),
                    notice: "Compra registrada: #{helpers.quantity_with_unit(@purchase.quantity, @purchase.unit)} " \
                            "de #{@purchase.ingredient.name}. Lance a próxima."
      elsif @purchase.persisted?
        redirect_to admin_purchases_path, notice: "Compra registrada com sucesso."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @purchase.update(purchase_params)
        redirect_to admin_purchases_path, notice: "Compra atualizada com sucesso."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @purchase.destroy
      redirect_to admin_purchases_path, notice: "Compra removida."
    end

    private

    def set_purchase
      @purchase = Purchase.find(params[:id])
      authorize @purchase
    end

    def purchase_params
      params.require(:purchase).permit(:ingredient_id, :quantity, :unit, :amount_paid,
                                       :supplier, :purchased_on)
    end
  end
end
