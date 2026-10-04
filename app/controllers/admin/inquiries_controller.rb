module Admin
  class InquiriesController < BaseController
    before_action :set_inquiry, only: %i[show update]

    def index
      # `?status=` comes from the dashboard ("pendentes"). An unrecognised value
      # falls back to the full list.
      @status_filter = params[:status].presence_in(Inquiry::STATUSES)
      @inquiries = policy_scope(Inquiry).recent
      @inquiries = @inquiries.where(status: @status_filter) if @status_filter
    end

    def show
    end

    def update
      if @inquiry.update(inquiry_params)
        redirect_to admin_inquiry_path(@inquiry), notice: "Status do pedido de orçamento atualizado."
      else
        render :show, status: :unprocessable_entity
      end
    end

    private

    def set_inquiry
      @inquiry = Inquiry.find(params[:id])
      authorize @inquiry
    end

    def inquiry_params
      params.require(:inquiry).permit(:status)
    end
  end
end
