require "rails_helper"

RSpec.describe "Admin::Purchases" do
  before { sign_in create(:admin_user) }

  describe "GET /admin/purchases" do
    it "shows the derived unit price" do
      ingredient = create(:ingredient, base_unit: "kg")
      create(:purchase, ingredient: ingredient, quantity: 12, unit: "kg", amount_paid: "720.00")

      get admin_purchases_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include("R$ 60,00")
    end

    it "filters by ingredient" do
      wanted = create(:ingredient, name: "Picanha")
      other = create(:ingredient, name: "Arroz")
      create(:purchase, ingredient: wanted)
      create(:purchase, ingredient: other)

      get admin_purchases_path(ingredient_id: wanted.id)

      expect(response.body).to include("Picanha")
      expect(response.body).not_to include("Arroz")
    end
  end

  describe "GET /admin/purchases/new" do
    it "starts at the unit the chosen ingredient is measured in" do
      milk = create(:ingredient, base_unit: "l")

      get new_admin_purchase_path(ingredient_id: milk.id)

      expect(Nokogiri::HTML(response.body).at_css("select[name='purchase[unit]'] option[selected]")["value"])
        .to eq("l")
    end

    it "offers the ingredients through a searchable field backed by the real select" do
      create(:ingredient, name: "Açúcar Cristal")
      milk = create(:ingredient, name: "Leite Integral", base_unit: "l")

      get new_admin_purchase_path(ingredient_id: milk.id)

      field = Nokogiri::HTML(response.body).at_css("[data-controller=combobox]")
      expect(field.at_css("button[aria-haspopup=listbox][autofocus]")).to be_present
      expect(field.at_css("input[role=combobox]")).to be_present
      select = field.at_css("select[name='purchase[ingredient_id]'][data-unit-select-target=item]")
      expect(select.css("option").map(&:text)).to include("Açúcar Cristal", "Leite Integral")
      expect(select.at_css("option[selected]")["value"]).to eq(milk.id.to_s)
    end
  end

  describe "POST /admin/purchases" do
    it "records a purchase" do
      ingredient = create(:ingredient, base_unit: "kg")

      expect {
        post admin_purchases_path, params: {
          purchase: {
            ingredient_id: ingredient.id, quantity: "12", unit: "kg",
            amount_paid: "720.00", supplier: "Açougue", purchased_on: Date.current.to_s
          }
        }
      }.to change(Purchase, :count).by(1)

      expect(response).to redirect_to(admin_purchases_path)
    end

    it "takes a comma decimal and shows it back with a comma on edit" do
      ingredient = create(:ingredient, base_unit: "kg")

      post admin_purchases_path, params: {
        purchase: {
          ingredient_id: ingredient.id, quantity: "2,5", unit: "kg",
          amount_paid: "100.00", purchased_on: Date.current.to_s
        }
      }

      purchase = Purchase.last
      expect(purchase.quantity).to eq(BigDecimal("2.5"))

      get edit_admin_purchase_path(purchase)
      input = Nokogiri::HTML(response.body).at_css("input[name='purchase[quantity]']")
      expect(input["value"]).to eq("2,5")
      expect(input["inputmode"]).to eq("decimal")
    end

    it "goes back to a new purchase with the receipt's date and supplier when asked" do
      ingredient = create(:ingredient, name: "Picanha", base_unit: "kg")
      date = Date.new(2026, 9, 30)

      post admin_purchases_path, params: {
        another: "Salvar e lançar outra",
        purchase: {
          ingredient_id: ingredient.id, quantity: "12", unit: "kg",
          amount_paid: "720.00", supplier: "Açougue", purchased_on: date.to_s
        }
      }

      expect(response).to redirect_to(new_admin_purchase_path(purchased_on: date, supplier: "Açougue"))
      expect(flash[:notice]).to eq("Compra registrada: 12 kg de Picanha. Lance a próxima.")

      follow_redirect!
      form = Nokogiri::HTML(response.body)
      expect(form.at_css("input[name='purchase[purchased_on]']")["value"]).to eq("2026-09-30")
      expect(form.at_css("input[name='purchase[supplier]']")["value"]).to eq("Açougue")
      expect(form.at_css("select[name='purchase[ingredient_id]'] option[selected]")).to be_nil
    end

    it "rejects a unit from another dimension" do
      ingredient = create(:ingredient, base_unit: "kg")

      expect {
        post admin_purchases_path, params: {
          purchase: {
            ingredient_id: ingredient.id, quantity: "12", unit: "l",
            amount_paid: "720.00", purchased_on: Date.current.to_s
          }
        }
      }.not_to change(Purchase, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("não é compatível")
    end
  end

  describe "PATCH /admin/purchases/:id" do
    it "updates a purchase" do
      purchase = create(:purchase)

      patch admin_purchase_path(purchase), params: { purchase: { amount_paid: "199.90" } }

      expect(response).to redirect_to(admin_purchases_path)
      expect(purchase.reload.amount_paid).to eq(BigDecimal("199.90"))
    end
  end

  describe "DELETE /admin/purchases/:id" do
    it "removes a purchase" do
      purchase = create(:purchase)

      expect { delete admin_purchase_path(purchase) }.to change(Purchase, :count).by(-1)
    end
  end
end
