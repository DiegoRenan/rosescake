require "rails_helper"

RSpec.describe "Admin::Calendars" do
  include ActiveSupport::Testing::TimeHelpers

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
      expect(response.body).to include("1 encomenda no mês")
    end

    it "lays out whole weeks from Sunday and counts only the month's orders" do
      create(:order, event_date: Date.new(2026, 9, 27)) # Sunday before 1 October, still on the grid

      get admin_calendar_path(month: "2026-10")

      cells = month_grid.css("div.grid-cols-7")[1].element_children
      expect(cells.size).to eq(35)
      expect(cells.first.at_css("summary").text.strip).to eq("27")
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

    describe "going to a month" do
      it "opens the month and year picked" do
        get admin_calendar_path(month_of_year: "12", year: "2027")

        page = Nokogiri::HTML(response.body)
        expect(page.at_css("h1").text).to eq("Dezembro de 2027")
        expect(page.at_css("select[name=month_of_year] option[selected]").text).to eq("Dezembro")
        expect(page.at_css("select[name=year] option[selected]").text).to eq("2027")
        expect(page.at_css("#calendar-selected-day")).to be_nil
      end

      it "offers the years around today and the one showing" do
        get admin_calendar_path(month: "2040-01")

        years = Nokogiri::HTML(response.body).css("select[name=year] option").map(&:text)
        expect(years).to include((Date.current.year + 3).to_s, "2040")
      end

      it "falls back to the current month on a month it cannot read" do
        get admin_calendar_path(month_of_year: "13", year: "2027")

        expect(response).to have_http_status(:success)
        expect(Nokogiri::HTML(response.body).at_css("h1").text).to end_with(Date.current.year.to_s)
      end
    end

    it "sums up the month by status and counts each day" do
      create_list(:order, 2, status: "confirmed", event_date: Date.new(2027, 12, 18))
      create(:order, status: "pending", event_date: Date.new(2027, 12, 18))
      create(:order, status: "pending", event_date: Date.new(2027, 12, 4))
      create(:order, status: "completed", event_date: Date.new(2027, 12, 2))
      create(:order, status: "confirmed", event_date: Date.new(2028, 1, 1)) # on the grid, not in the month

      get admin_calendar_path(month: "2027-12")

      summary = Nokogiri::HTML(response.body).at_css("#calendar-month-summary").text.squish
      expect(summary).to eq("5 encomendas no mês 1 concluída 2 confirmadas 2 pendentes Esconder orçamentos")
      day = month_grid.at_css("a[href='#{admin_calendar_path(date: "2027-12-18")}']").ancestors("p").first
      expect(day.at_css("span[title]").text).to eq("3")
    end

    describe "picking a date" do
      it "opens the date's month and lists its deliveries" do
        order = create(:order, customer_name: "Ana Souza", event_date: Date.new(2027, 3, 14),
                               delivery_street: "Rua Augusta", delivery_number: "500", delivery_neighborhood: "Consolação")
        create(:order, customer_name: "Outro dia", event_date: Date.new(2027, 3, 15))

        get admin_calendar_path(date: "2027-03-14")

        page = Nokogiri::HTML(response.body)
        expect(page.at_css("h1").text).to eq("Março de 2027")
        expect(page.at_css("input[type=date][name=date]")["value"]).to eq("2027-03-14")
        day = page.at_css("#calendar-selected-day")
        expect(day.at_css("h2").text.squish).to eq("Entregas em 14 de março de 2027")
        expect(day.at_css("a[href='#{admin_order_path(order)}']").text.squish).to include("Ana Souza", "Rua Augusta, 500 — Consolação")
        expect(day.text).not_to include("Outro dia")
      end

      it "says so when nothing is scheduled that day" do
        create(:order, status: "cancelled", event_date: Date.new(2027, 3, 14))

        get admin_calendar_path(date: "2027-03-14")

        expect(Nokogiri::HTML(response.body).at_css("#calendar-selected-day").text).to include("Nenhuma entrega agendada para este dia.")
      end

      it "links each day of the grid to its deliveries" do
        get admin_calendar_path(month: "2026-10")

        link = month_grid.at_css("a[href='#{admin_calendar_path(date: "2026-10-24")}']")
        expect(link.ancestors("details").first.at_css("summary").text.strip).to eq("24")
      end

      it "ignores a date it cannot read" do
        get admin_calendar_path(date: "31/02/2027", month: "2026-10")

        page = Nokogiri::HTML(response.body)
        expect(page.at_css("h1").text).to eq("Outubro de 2026")
        expect(page.at_css("#calendar-selected-day")).to be_nil
      end
    end

    describe "pedidos de orçamento" do
      it "shows them apart on their event date, leaving cancelled ones out" do
        inquiry = create(:inquiry, name: "Beatriz", event_date: Date.new(2026, 10, 24))
        create(:inquiry, name: "Desistiu", status: "cancelled", event_date: Date.new(2026, 10, 24))

        get admin_calendar_path(month: "2026-10")

        chip = month_grid.at_css("a[href='#{admin_inquiry_path(inquiry)}']")
        expect(chip.text).to eq("Orçamento · Beatriz")
        expect(chip["class"]).to include("border-dashed")
        expect(response.body).not_to include("Desistiu")
        expect(Nokogiri::HTML(response.body).at_css("#calendar-month-summary").text.squish).to include("1 orçamento em aberto")
      end

      it "lists them under the picked day, after its deliveries" do
        create(:inquiry, name: "Beatriz", event_date: Date.new(2026, 10, 24))

        get admin_calendar_path(date: "2026-10-24")

        day = Nokogiri::HTML(response.body).at_css("#calendar-selected-day").text.squish
        expect(day).to include("Nenhuma entrega agendada para este dia. Há pedido de orçamento para ele", "Pedidos de orçamento", "Beatriz")
      end

      it "hides them for the session when asked" do
        create(:inquiry, name: "Beatriz", event_date: Date.new(2026, 10, 24))

        get admin_calendar_path(month: "2026-10", inquiries: "hide")
        expect(response.body).not_to include("Orçamento · Beatriz")
        expect(response.body).to include("Mostrar orçamentos")

        get admin_calendar_path(month: "2026-10")
        expect(response.body).not_to include("Orçamento · Beatriz")

        get admin_calendar_path(month: "2026-10", inquiries: "show")
        expect(response.body).to include("Orçamento · Beatriz")
      end
    end

    describe "orders without an event date" do
      it "warns about the open ones and links to them" do
        create_list(:order, 2, status: "pending", event_date: nil)
        create(:order, status: "contacted", event_date: nil)
        create(:order, status: "confirmed", event_date: nil)
        create(:order, status: "cancelled", event_date: nil)

        get admin_calendar_path

        notice = Nokogiri::HTML(response.body).at_css("#calendar-undated")
        expect(notice.text.squish).to start_with("3 encomendas em aberto estão sem data do evento")
        expect(notice.at_css("a")["href"]).to eq(admin_orders_path(undated: 1))
      end

      it "says nothing when every open order has a date" do
        create(:order, status: "pending", event_date: Date.current)

        get admin_calendar_path

        expect(Nokogiri::HTML(response.body).at_css("#calendar-undated")).to be_nil
      end
    end

    it "lists the days with orders on the phone" do
      # Not today, whatever day the suite runs: today's heading adds "· hoje".
      travel_to(Time.zone.local(2026, 10, 1)) do
        create(:order, customer_name: "Ana Souza", event_date: Date.new(2026, 10, 24))

        get admin_calendar_path(month: "2026-10")
      end

      phone = Nokogiri::HTML(response.body).at_css("#calendar-agenda")
      expect(phone.at_css("h2").text.squish).to eq("Sáb, 24/10 1 encomenda")
      expect(phone.text).to include("Ana Souza")
    end
  end

  it "is in the admin menu" do
    get admin_root_path

    expect(Nokogiri::HTML(response.body).at_css("aside nav a[href='#{admin_calendar_path}']").text.strip).to eq("Calendário")
  end

  it "links each day to a new order on that date" do
    get admin_calendar_path(month: "2026-11")

    expect(response.body).to include(new_admin_order_path(event_date: "2026-11-15"))
  end

  it "gives each day a choice between seeing its events and adding an order" do
    get admin_calendar_path(month: "2026-11")

    day = Nokogiri::HTML(response.body).at_css("#calendar-month details:has(a[href='#{new_admin_order_path(event_date: "2026-11-15")}'])")
    expect(day.at_css("summary").text.strip).to eq("15")
    expect(day.at_css("a[href='#{admin_calendar_path(date: "2026-11-15")}']").text.strip).to eq("Ver eventos do dia")
    expect(day.text).to include("Adicionar encomenda")
  end

  it "offers to add an order on the picked day" do
    get admin_calendar_path(date: "2026-11-15")

    expect(response.body).to include("+ Adicionar encomenda")
  end
end
