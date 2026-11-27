module Admin
  class DashboardController < BaseController
    # The dashboard is not a Pundit resource: skip the scope/authorize guards.
    skip_after_action :verify_authorized
    skip_after_action :verify_policy_scoped

    def index
      @products_count   = Product.unarchived.count
      @categories_count = Category.count
      @orders_count     = Order.unclosed.count
      @pending_orders   = Order.where(status: "pending").count
      @pending_inquiries = Inquiry.where(status: "pending").count
      @recent_orders    = Order.includes(:user).recent.limit(5)

      # Costing maturity. The recipe cascade moves products to "review" in the
      # background, so this panel is the only place those products surface.
      # Counted per status rather than as one total: "incomplete" is a cost that
      # is known to be wrong, "review" only wants a second look, and the admin
      # deals with them differently.
      @costing_counts = {
        Product => Product.unarchived.needs_attention.group(:status).count,
        Recipe  => Recipe.needs_attention.group(:status).count
      }
    end
  end
end
