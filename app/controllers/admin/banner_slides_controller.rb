module Admin
  class BannerSlidesController < BaseController
    before_action :set_banner_slide, only: %i[edit update destroy move toggle]

    def index
      @banner_slides = policy_scope(BannerSlide).ordered
                         .with_attached_desktop_image
    end

    def new
      @banner_slide = BannerSlide.new
      authorize @banner_slide
    end

    def create
      @banner_slide = BannerSlide.new(banner_slide_params)
      authorize @banner_slide

      if @banner_slide.save
        redirect_to admin_banner_slides_path, notice: "Slide criado com sucesso."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      remove_mobile = params[:remove_mobile_image] == "1" && !params.dig(:banner_slide, :mobile_image)

      if @banner_slide.update(banner_slide_params)
        @banner_slide.mobile_image.purge_later if remove_mobile
        redirect_to admin_banner_slides_path, notice: "Slide atualizado com sucesso."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @banner_slide.destroy
      redirect_to admin_banner_slides_path, notice: "Slide removido."
    end

    def move
      @banner_slide.move(params[:direction])
      redirect_to admin_banner_slides_path
    end

    def toggle
      @banner_slide.update!(active: !@banner_slide.active)
      redirect_to admin_banner_slides_path,
                  notice: @banner_slide.active? ? "Slide ativado." : "Slide desativado."
    end

    private

    def set_banner_slide
      @banner_slide = BannerSlide.find(params[:id])
      authorize @banner_slide
    end

    def banner_slide_params
      params.fetch(:banner_slide, {}).permit(:title, :subtitle, :cta_label, :cta_path, :alt_text,
                                           :active, :desktop_image, :mobile_image)
    end
  end
end
