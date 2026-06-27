module Admin
  class DashboardController < BaseController
    # The dashboard is not a Pundit resource: skip the scope/authorize guards.
    skip_after_action :verify_authorized
    skip_after_action :verify_policy_scoped

    def index
      @products_count   = Product.count
      @categories_count = Category.count
      @orders_count     = Order.count
      @pending_orders   = Order.where(status: "pending").count
      @inquiries_count  = Inquiry.count
      @recent_orders    = Order.includes(:user).recent.limit(5)
    end
  end
end
