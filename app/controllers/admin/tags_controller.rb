module Admin
  class TagsController < BaseController
    before_action :set_tag, only: %i[edit update destroy]

    def index
      @tags = policy_scope(Tag).ordered
      # Archived products are off every list, so they do not count as users.
      @product_counts = ProductTag.where(product_id: Product.unarchived.select(:id)).group(:tag_id).count
    end

    def new
      @tag = Tag.new
      authorize @tag
    end

    def create
      @tag = Tag.new(tag_params)
      authorize @tag
      saved = @tag.save

      # The "Nova tag" dialog of the product form posts with `inline` and gets
      # Turbo Streams back, so what was already typed or ticked there stays. The
      # CRUD screen's form also accepts Turbo Stream, hence the explicit flag.
      if params[:inline].present? && request.format.turbo_stream?
        render :create, status: saved ? :ok : :unprocessable_entity
      elsif saved
        redirect_to admin_tags_path, notice: "Tag criada com sucesso."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @tag.update(tag_params)
        redirect_to admin_tags_path, notice: "Tag atualizada com sucesso."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @tag.destroy
      redirect_to admin_tags_path, notice: "Tag removida."
    end

    private

    def set_tag
      @tag = Tag.find(params[:id])
      authorize @tag
    end

    def tag_params
      params.require(:tag).permit(:name)
    end
  end
end
