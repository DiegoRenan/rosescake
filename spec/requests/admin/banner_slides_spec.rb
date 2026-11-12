require "rails_helper"

RSpec.describe "Admin::BannerSlides" do
  describe "access" do
    it "sends visitors to sign in" do
      get admin_banner_slides_path

      expect(response).to redirect_to(new_admin_user_session_path)
    end
  end

  context "signed in as admin" do
    before { sign_in create(:admin_user) }

    let(:valid_params) do
      { banner_slide: { title: "Adoce seus momentos", subtitle: "Bolos sob encomenda",
                        cta_label: "Fazer Encomenda", cta_path: "/orders/new",
                        desktop_image: banner_file } }
    end

    describe "GET /admin/banner_slides" do
      it "lists the slides in order" do
        create(:banner_slide, title: "Primeiro")
        create(:banner_slide, title: "Segundo", active: false)

        get admin_banner_slides_path

        expect(response).to have_http_status(:success)
        expect(response.body.index("Primeiro")).to be < response.body.index("Segundo")
        expect(response.body).to include("Inativo")
      end

      it "explains the empty state" do
        get admin_banner_slides_path

        expect(response.body).to include("Nenhum slide cadastrado")
      end
    end

    describe "POST /admin/banner_slides" do
      it "creates a slide with the photo" do
        expect { post admin_banner_slides_path, params: valid_params }.to change(BannerSlide, :count).by(1)

        expect(response).to redirect_to(admin_banner_slides_path)
        expect(BannerSlide.last.desktop_image).to be_attached
      end

      it "re-renders with the typed values when the photo is missing" do
        params = { banner_slide: valid_params[:banner_slide].except(:desktop_image) }

        expect { post admin_banner_slides_path, params: params }.not_to change(BannerSlide, :count)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.body).to include("Adoce seus momentos")
        expect(response.body).to include("Desktop image").or include("obrigatória")
      end

      it "refuses an unsafe button link" do
        params = { banner_slide: valid_params[:banner_slide].merge(cta_path: "javascript:alert(1)") }

        expect { post admin_banner_slides_path, params: params }.not_to change(BannerSlide, :count)
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    describe "PATCH /admin/banner_slides/:id" do
      let!(:slide) { create(:banner_slide, title: "Antigo") }

      it "updates the text" do
        patch admin_banner_slide_path(slide), params: { banner_slide: { title: "Novo" } }

        expect(response).to redirect_to(admin_banner_slides_path)
        expect(slide.reload.title).to eq("Novo")
      end

      it "removes the mobile photo when asked" do
        slide.mobile_image.attach(banner_file)

        patch admin_banner_slide_path(slide), params: { remove_mobile_image: "1" }

        expect(response).to redirect_to(admin_banner_slides_path)
        expect(slide.reload.mobile_image).not_to be_attached
      end

      it "keeps the page and shows errors on invalid data" do
        patch admin_banner_slide_path(slide), params: { banner_slide: { title: "" } }

        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    describe "PATCH /admin/banner_slides/:id/move" do
      it "moves the slide up" do
        first, second = create_list(:banner_slide, 2)

        patch move_admin_banner_slide_path(second, direction: "up")

        expect(BannerSlide.ordered).to eq([ second, first ])
      end
    end

    describe "PATCH /admin/banner_slides/:id/toggle" do
      it "turns a slide off and on" do
        slide = create(:banner_slide)

        patch toggle_admin_banner_slide_path(slide)
        expect(slide.reload.active).to be(false)

        patch toggle_admin_banner_slide_path(slide)
        expect(slide.reload.active).to be(true)
      end
    end

    describe "DELETE /admin/banner_slides/:id" do
      it "removes the slide" do
        slide = create(:banner_slide)

        expect { delete admin_banner_slide_path(slide) }.to change(BannerSlide, :count).by(-1)
        expect(response).to redirect_to(admin_banner_slides_path)
      end
    end
  end
end
