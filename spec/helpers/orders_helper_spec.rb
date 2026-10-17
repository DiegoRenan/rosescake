require "rails_helper"

RSpec.describe OrdersHelper do
  describe "#order_headline" do
    it "says what happens next for each status" do
      expect(helper.order_headline(build(:order, status: "pending")).first).to eq("Encomenda recebida")
      expect(helper.order_headline(build(:order, status: "contacted")).first).to eq("Combinando os detalhes")
      expect(helper.order_headline(build(:order, status: "completed")).first).to eq("Encomenda entregue")
      expect(helper.order_headline(build(:order, status: "cancelled"))).to eq([ "Encomenda cancelada", nil ])
    end

    it "gives the event date of a confirmed order when there is one" do
      expect(helper.order_headline(build(:order, status: "confirmed", event_date: Date.new(2026, 10, 24))).first)
        .to eq("Confirmada para 24 de outubro de 2026")
      expect(helper.order_headline(build(:order, status: "confirmed", event_date: nil)).first).to eq("Encomenda confirmada")
    end
  end

  describe "#order_whatsapp_url" do
    it "is nil when the shop has no WhatsApp" do
      SiteSetting.instance.update!(whatsapp: "")

      expect(helper.order_whatsapp_url(build_stubbed(:order))).to be_nil
    end
  end
end
