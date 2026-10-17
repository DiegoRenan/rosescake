module Admin
  # The month's orders on a calendar, each on its event date, to see at a
  # glance which days have deliveries. Cancelled orders stay out. Pedidos de
  # orçamento with an event date show too, apart, as demand still coming in.
  class CalendarsController < BaseController
    def show
      authorize Order, :index?
      # "Ir para a data" (`?date=`) opens that day's month with the day picked;
      # otherwise `?month=`, else the current month.
      @selected = date_param
      @month = @selected&.beginning_of_month || month_param || Date.current.beginning_of_month
      # Whole weeks, Sunday first, so the grid starts and ends on a full row.
      @days = (@month.beginning_of_week(:sunday)..@month.end_of_month.end_of_week(:sunday)).to_a
      @orders_by_day = policy_scope(Order).where(event_date: @days.first..@days.last)
                                          .where.not(status: "cancelled").includes(:user)
                                          .order(:created_at)
                                          .group_by(&:event_date)
      month_orders = @orders_by_day.select { |day, _| day.month == @month.month }.values.flatten
      @month_count = month_orders.size
      # How much of the month is settled: completed is delivered, confirmed is
      # firm, pending may fall through.
      @month_status_counts = month_orders.map(&:status).tally
      @selected_orders = @orders_by_day.fetch(@selected, []) if @selected

      # "Esconder orçamentos" sticks for the session, across months and days.
      session[:calendar_inquiries] = params[:inquiries] if params[:inquiries].in?(%w[show hide])
      @show_inquiries = session[:calendar_inquiries] != "hide"
      @inquiries_by_day = @show_inquiries ? inquiries_by_day : {}
      @month_inquiry_count = @inquiries_by_day.sum { |day, inquiries| day.month == @month.month ? inquiries.size : 0 }
      @selected_inquiries = @inquiries_by_day.fetch(@selected, []) if @selected

      # Orders still being settled with no event date are on no day at all:
      # say so, or the month looks freer than it is.
      @undated_count = policy_scope(Order).undated_open.count
    end

    private

    def inquiries_by_day
      policy_scope(Inquiry).where(event_date: @days.first..@days.last)
                           .where.not(status: "cancelled")
                           .order(:created_at)
                           .group_by(&:event_date)
    end

    # "2026-10-24", as a date field sends it; anything else picks no day.
    def date_param
      Date.strptime(params[:date].to_s, "%Y-%m-%d")
    rescue Date::Error
      nil
    end

    # "2026-10" from the arrows, or `year` and `month_of_year` from "Ir para o
    # mês"; anything else falls back to the current month.
    def month_param
      if params[:year].present? && params[:month_of_year].present?
        Date.new(Integer(params[:year], 10), Integer(params[:month_of_year], 10), 1)
      else
        Date.strptime(params[:month].to_s, "%Y-%m")
      end
    rescue Date::Error, ArgumentError
      nil
    end
  end
end
