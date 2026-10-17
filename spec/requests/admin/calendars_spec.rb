require "rails_helper"

RSpec.describe "Admin::Calendars" do
  before { sign_in create(:admin_user) }

  def month_grid
    Nokogiri::HTML(response.body).at_css("#calendar-month")
  end

  describe "GET /admin/calendar" do
    it "shows the current month by default, with today marked" do
      get admin_calendar_path

      title = "#{I18n.t("date.month_names")[Date.current.month].capitalize} de #{Date.current.year}"
      expect(Nokogiri::HTML(response.body).at_css("h1").text).to eq(title)
      expect(month_grid.at_css("[aria-current=date]").text.squish).to start_with(Date.current.day.to_s)
    end

    it "puts each order on its event date, linked, leaving cancelled ones out" do
      order = create(:order, customer_name: "Ana Souza", total: "150.00", event_date: Date.new(2026, 10, 24))
      create(:order, customer_name: "Cancelada", status: "cancelled", event_date: Date.new(2026, 10, 24))
      create(:order, customer_name: "Sem data", event_date: nil)

      get admin_calendar_path(month: "2026-10")

      chip = month_grid.at_css("a[href='#{admin_order_path(order)}']")
      expect(chip.text).to eq("Ana Souza · R$ 150,00")
      expect(response.body).not_to include("Cancelada", "Sem data")
      expect(response.body).to include("1 encomenda para entregar")
    end

    it "lays out whole weeks from Sunday and counts only the month's orders" do
      create(:order, event_date: Date.new(2026, 9, 27)) # Sunday before 1 October, still on the grid

      get admin_calendar_path(month: "2026-10")

      cells = month_grid.css("div.grid-cols-7")[1].element_children
      expect(cells.size).to eq(35)
      expect(cells.first.text.squish).to start_with("27")
      expect(response.body).to include("Nenhuma encomenda neste mês")
    end

    it "moves a month at a time" do
      get admin_calendar_path(month: "2026-12")

      page = Nokogiri::HTML(response.body)
      expect(page.at_css("a[aria-label='Mês anterior']")["href"]).to eq(admin_calendar_path(month: "2026-11"))
      expect(page.at_css("a[aria-label='Próximo mês']")["href"]).to eq(admin_calendar_path(month: "2027-01"))
    end

    it "falls back to the current month on a month it cannot read" do
      get admin_calendar_path(month: "outubro")

      expect(response).to have_http_status(:success)
      expect(Nokogiri::HTML(response.body).at_css("h1").text).to end_with(Date.current.year.to_s)
    end

    it "lists the days with orders on the phone" do
      create(:order, customer_name: "Ana Souza", event_date: Date.new(2026, 10, 24))

      get admin_calendar_path(month: "2026-10")

      phone = Nokogiri::HTML(response.body).at_css("#calendar-agenda")
      expect(phone.at_css("h2").text.squish).to eq("Sáb, 24/10")
      expect(phone.text).to include("Ana Souza")
    end
  end

  it "is in the admin menu" do
    get admin_root_path

    expect(Nokogiri::HTML(response.body).at_css("aside nav a[href='#{admin_calendar_path}']").text.strip).to eq("Calendário")
  end
end
