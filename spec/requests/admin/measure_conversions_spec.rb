require "rails_helper"

RSpec.describe "Admin::MeasureConversions" do
  let(:settings_path) { admin_site_settings_section_path("medidas-caseiras") }

  it "requires an admin session" do
    post admin_measure_conversions_path, params: { measure_conversion: { measure: "xicara" } }
    expect(response).to redirect_to(new_admin_user_session_path)
  end

  describe "with an admin session" do
    before { sign_in create(:admin_user) }

    it "lists the defaults on the settings page" do
      get admin_site_settings_section_path("medidas-caseiras")

      expect(response.body).to include("Medidas caseiras")
      expect(response.body).to include("1 colher de sopa")
      expect(MeasureConversion.defaults.count).to eq(KitchenMeasure::CODES.size)
    end

    it "creates an exception for an ingredient" do
      flour = create(:ingredient, base_unit: "kg")

      expect {
        post admin_measure_conversions_path, params: {
          measure_conversion: { ingredient_id: flour.id, measure: "colher_sopa", quantity: "7.5", unit: "g" }
        }
      }.to change(MeasureConversion, :count).by(1)

      expect(response).to redirect_to(settings_path)
      expect(MeasureConversion.last.ingredient).to eq(flour)
    end

    it "updates a default" do
      conversion = create(:measure_conversion, measure: "xicara", quantity: 240, unit: "ml")

      patch admin_measure_conversion_path(conversion), params: { measure_conversion: { quantity: "250", unit: "ml" } }

      expect(response).to redirect_to(settings_path)
      expect(conversion.reload.quantity).to eq(250)
    end

    it "keeps a new exception as typed when it does not save" do
      flour = create(:ingredient, base_unit: "kg")

      expect {
        post admin_measure_conversions_path, params: {
          measure_conversion: { ingredient_id: flour.id, measure: "xicara", quantity: "0", unit: "g" }
        }
      }.not_to change(MeasureConversion.exceptions, :count)

      form = Nokogiri::HTML(response.body).at_css("form[action='#{admin_measure_conversions_path}']")
      expect(response).to have_http_status(:unprocessable_entity)
      expect(form.text).to include("Quantidade deve ser maior que 0")
      expect(form.at_css("select[name='measure_conversion[ingredient_id]'] option[selected]")["value"]).to eq(flour.id.to_s)
      expect(form.at_css("select[name='measure_conversion[measure]'] option[selected]")["value"]).to eq("xicara")
    end

    it "keeps an edited row as typed when it does not save" do
      MeasureConversion.ensure_defaults!
      conversion = MeasureConversion.defaults.find_by!(measure: "xicara")

      patch admin_measure_conversion_path(conversion), params: { measure_conversion: { quantity: "-5", unit: "ml" } }

      form = Nokogiri::HTML(response.body).at_css("form[action='#{admin_measure_conversion_path(conversion)}']")
      expect(response).to have_http_status(:unprocessable_entity)
      expect(form.at_css("input[name='measure_conversion[quantity]']")["value"]).to eq("-5")
      expect(form.text).to include("Quantidade deve ser maior que 0")
      expect(conversion.reload.quantity).to be_positive
    end

    it "explains why a default cannot be removed" do
      conversion = create(:measure_conversion)

      delete admin_measure_conversion_path(conversion)

      expect(response).to redirect_to(settings_path)
      expect(flash[:alert]).to include("não pode ser removida")
      expect(MeasureConversion.exists?(conversion.id)).to be(true)
    end

    it "removes an exception" do
      conversion = create(:measure_conversion, :for_ingredient)

      expect { delete admin_measure_conversion_path(conversion) }.to change(MeasureConversion, :count).by(-1)
    end
  end
end
