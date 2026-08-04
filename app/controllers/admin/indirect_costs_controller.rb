module Admin
  class IndirectCostsController < BaseController
    before_action :set_indirect_cost, only: %i[edit update destroy]

    def index
      @indirect_costs = policy_scope(IndirectCost).ordered
    end

    def new
      @indirect_cost = IndirectCost.new
      authorize @indirect_cost
    end

    def create
      @indirect_cost = IndirectCost.new(indirect_cost_params)
      authorize @indirect_cost

      if @indirect_cost.save
        redirect_to admin_indirect_costs_path, notice: "Custo indireto criado com sucesso."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @indirect_cost.update(indirect_cost_params)
        redirect_to admin_indirect_costs_path, notice: "Custo indireto atualizado com sucesso."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @indirect_cost.destroy
      redirect_to admin_indirect_costs_path, notice: "Custo indireto removido."
    end

    private

    def set_indirect_cost
      @indirect_cost = IndirectCost.find(params[:id])
      authorize @indirect_cost
    end

    def indirect_cost_params
      params.require(:indirect_cost).permit(:name, :kind, :value, :notes, :active, :position)
    end
  end
end
