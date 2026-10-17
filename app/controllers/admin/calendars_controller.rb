module Admin
  # The month's orders on a calendar, each on its event date, to see at a
  # glance which days have deliveries. Cancelled orders stay out.
  class CalendarsController < BaseController
    def show
      authorize Order, :index?
      @month = month_param || Date.current.beginning_of_month
      # Whole weeks, Sunday first, so the grid starts and ends on a full row.
      @days = (@month.beginning_of_week(:sunday)..@month.end_of_month.end_of_week(:sunday)).to_a
      @orders_by_day = policy_scope(Order).where(event_date: @days.first..@days.last)
                                          .where.not(status: "cancelled").includes(:user)
                                          .order(:created_at)
                                          .group_by(&:event_date)
      @month_count = @orders_by_day.sum { |day, orders| day.month == @month.month ? orders.size : 0 }
    end

    private

    # "2026-10"; anything else falls back to the current month.
    def month_param
      Date.strptime(params[:month].to_s, "%Y-%m")
    rescue Date::Error
      nil
    end
  end
end
