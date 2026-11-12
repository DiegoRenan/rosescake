require "rails_helper"

RSpec.describe BannerSlide do
  subject(:slide) { build(:banner_slide) }

  it "is valid with a title and a desktop image" do
    expect(slide).to be_valid
  end

  it "requires a title of at most 70 characters" do
    slide.title = ""
    expect(slide).not_to be_valid

    slide.title = "a" * 71
    expect(slide).not_to be_valid
  end

  it "requires a desktop image" do
    slide.desktop_image.detach
    expect(build(:banner_slide).tap { |s| s.desktop_image.detach }).not_to be_valid
  end

  it "rejects an image with a disallowed type" do
    slide.desktop_image.attach(banner_file(fixture: "banner.gif", type: "image/gif"))

    expect(slide).not_to be_valid
    expect(slide.errors[:desktop_image].join).to include("PNG")
  end

  it "rejects an image over the size limit" do
    slide.save!
    slide.desktop_image.blob.update_column(:byte_size, SiteSetting::MAX_IMAGE_SIZE + 1)

    expect(slide.reload).not_to be_valid
    expect(slide.errors[:desktop_image].join).to include("10 MB")
  end

  describe "button" do
    it "accepts a site path or an https link" do
      %w[/orders/new /products https://wa.me/5511999999999].each do |path|
        slide.assign_attributes(cta_label: "Ir", cta_path: path)
        expect(slide).to be_valid, path
      end
    end

    it "rejects javascript:, protocol-relative and plain http links" do
      [ "javascript:alert(1)", "//evil.example", "http://evil.example", "orders/new" ].each do |path|
        slide.assign_attributes(cta_label: "Ir", cta_path: path)
        expect(slide).not_to be_valid, path
      end
    end

    it "needs the label and the destination together" do
      slide.assign_attributes(cta_label: "Ir", cta_path: nil)
      expect(slide).not_to be_valid

      slide.assign_attributes(cta_label: nil, cta_path: "/products")
      expect(slide).not_to be_valid
    end

    it "is optional" do
      slide.assign_attributes(cta_label: nil, cta_path: nil)
      expect(slide).to be_valid
      expect(slide.cta?).to be(false)
    end
  end

  describe "limit" do
    it "refuses a slide beyond #{BannerSlide::MAX_SLIDES}" do
      create_list(:banner_slide, BannerSlide::MAX_SLIDES)

      extra = build(:banner_slide)
      expect(extra).not_to be_valid
      expect(extra.errors[:base].join).to include("no máximo")
    end
  end

  describe "ordering" do
    it "puts new slides last" do
      first = create(:banner_slide)
      second = create(:banner_slide)

      expect(described_class.ordered).to eq([ first, second ])
    end

    it "swaps places with the neighbour on #move" do
      first, second, third = create_list(:banner_slide, 3)

      third.move(:up)
      expect(described_class.ordered).to eq([ first, third, second ])

      first.move(:up)
      expect(described_class.ordered).to eq([ first, third, second ])

      first.move(:down)
      expect(described_class.ordered).to eq([ third, first, second ])
    end
  end

  it "lists only active slides in .active" do
    shown = create(:banner_slide)
    create(:banner_slide, active: false)

    expect(described_class.active).to eq([ shown ])
  end
end
