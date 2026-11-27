require "rails_helper"

RSpec.describe Product do
  describe "associations" do
    it { is_expected.to belong_to(:category) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:price) }
    it { is_expected.to validate_presence_of(:unit) }
    it { is_expected.to validate_numericality_of(:price).is_greater_than_or_equal_to(0) }
    it { is_expected.to validate_numericality_of(:min_quantity).only_integer.is_greater_than(0) }
  end

  describe "tags" do
    it "takes several tags, listed by name" do
      product = create(:product, tags: [ create(:tag, name: "Casamento"), create(:tag, name: "Aniversário") ])

      expect(product.reload.tags.map(&:name)).to eq([ "Aniversário", "Casamento" ])
    end

    it "drops the links when the product is destroyed, keeping the tags" do
      tag = create(:tag)
      product = create(:product, tags: [ tag ])

      expect { product.destroy }.to change(ProductTag, :count).by(-1)
      expect(tag.reload).to be_persisted
    end

    it ".tagged_with returns each product carrying the tag once" do
      wedding = create(:tag)
      cake = create(:product, tags: [ wedding, create(:tag) ])
      create(:product, tags: [ create(:tag) ])
      create(:product)

      expect(Product.tagged_with(wedding)).to contain_exactly(cake)
    end
  end

  describe "factory" do
    it "builds a valid product" do
      expect(build(:product)).to be_valid
    end
  end

  describe "scopes" do
    it ".active returns only active products" do
      active = create(:product, active: true)
      create(:product, active: false)

      expect(Product.active).to contain_exactly(active)
    end

    it ".active leaves out archived products, even if they were active" do
      create(:product, active: true, archived_at: Time.current)

      expect(Product.active).to be_empty
    end

    it ".unarchived returns active and inactive products that were not archived" do
      kept = create(:product, active: false)
      create(:product, archived_at: Time.current)

      expect(Product.unarchived).to contain_exactly(kept)
    end
  end

  describe "#restore!" do
    it "brings an archived product back, still inactive" do
      product = create(:product, active: true)
      product.archive!

      product.restore!

      expect(product.reload).not_to be_archived
      expect(Product.unarchived).to include(product)
      expect(Product.active).not_to include(product)
    end
  end

  describe "#archive!" do
    it "archives and deactivates the product without deleting it" do
      product = create(:product, active: true)

      product.archive!

      expect(product.reload).to be_archived
      expect(product).not_to be_active
      expect(Product.exists?(product.id)).to be(true)
    end

    it ".review returns only products under review" do
      review = create(:product, :review)
      create(:product)

      expect(Product.review).to contain_exactly(review)
    end
  end

  describe "#display_unit" do
    it "prices per unit and names the minimum when there is one" do
      expect(build(:product, unit: "unidade", min_quantity: 25).display_unit).to eq("por unidade · mínimo 25")
    end

    it "leaves the minimum out when it is a single unit" do
      expect(build(:product, unit: "bolo", min_quantity: 1).display_unit).to eq("por bolo")
    end
  end

  describe "sold by weight" do
    def by_weight(**attrs)
      build(:product, sold_by: "weight", price: "106.70", weight_min: 1, weight_max: 4, weight_step: "0.5", **attrs)
    end

    it "is sold by the unit unless told otherwise" do
      expect(build(:product)).not_to be_by_weight
    end

    it "rejects an unknown way of selling" do
      expect(build(:product, sold_by: "box")).not_to be_valid
    end

    it "needs a weight range when sold by weight" do
      product = build(:product, sold_by: "weight")

      expect(product).not_to be_valid
      expect(product.errors.attribute_names).to include(:weight_min, :weight_step)
    end

    it "rejects a max below the min" do
      expect(by_weight(weight_max: "0.5")).not_to be_valid
    end

    it "rejects a max that is not reached by the steps" do
      product = by_weight(weight_max: "3.7")

      expect(product).not_to be_valid
      expect(product.errors[:weight_max].join).to include("passo")
    end

    it "rejects a step that makes the list too long" do
      product = by_weight(weight_max: 10, weight_step: "0.1")

      expect(product).not_to be_valid
      expect(product.errors[:weight_step].join).to include("opções demais")
    end

    it "offers the weights from min to max by the step" do
      expect(by_weight.weight_options).to eq(%w[1 1.5 2 2.5 3 3.5 4].map { BigDecimal(it) })
    end

    it "accepts only offered weights" do
      product = by_weight

      expect(product.weight_option?("1.5")).to be(true)
      expect(product.weight_option?("1.25")).to be(false)
      expect(product.weight_option?("abc")).to be(false)
      expect(product.weight_option?(nil)).to be(false)
    end

    it "reads as per kg" do
      expect(by_weight.display_unit).to eq("por kg")
    end
  end

  describe "#composition_weight_kg" do
    it "is the weight of the composition in kg" do
      product = create(:product)
      create(:product_component, product: product, component: create(:ingredient, base_unit: "kg"),
                                 quantity: 2500, unit: "g")

      expect(product.composition_weight_kg).to eq(BigDecimal("2.5"))
    end

    it "is nil when nothing in the composition has a weight" do
      product = create(:product)
      create(:product_component, product: product, component: create(:ingredient, base_unit: "unidade"),
                                 quantity: 1, unit: "unidade")

      expect(product.composition_weight_kg).to be_nil
    end
  end

  describe "#yield_estimate" do
    let(:product) { create(:product) }
    let(:filling) do
      create(:recipe, yield_quantity: 1, yield_unit: "unidade").tap do |recipe|
        create(:recipe_item, recipe: recipe, component: create(:ingredient, base_unit: "kg"), quantity: 800, unit: "g")
      end
    end

    it "adds up what each component puts into one product" do
      create(:product_component, product: product, component: filling, quantity: 2, unit: "unidade")
      create(:product_component, product: product, component: create(:ingredient, base_unit: "l"),
                                 quantity: 200, unit: "ml")

      expect(product.yield_estimate.total).to eq(BigDecimal("1800"))
    end

    it "multiplies the per-person components by the headcount" do
      create(:product_component, product: product, component: filling, quantity: 1, unit: "unidade")
      create(:product_component, :per_person, product: product, component: create(:ingredient, base_unit: "kg"),
                                              quantity: 300, unit: "g")

      expect(product.yield_estimate(people_count: 10).total).to eq(BigDecimal("3800"))
    end

    # Without a headcount the per-person part has no total; the page shows it
    # apart, per person.
    it "leaves the per-person components out when no headcount is given" do
      create(:product_component, product: product, component: filling, quantity: 1, unit: "unidade")
      create(:product_component, :per_person, product: product, component: create(:ingredient, base_unit: "kg"),
                                              quantity: 300, unit: "g")

      expect(product.yield_estimate.total).to eq(BigDecimal("800"))
      expect(product.per_person_yield_estimate.total).to eq(BigDecimal("300"))
    end
  end

  describe "status" do
    it "defaults to complete" do
      expect(described_class.new).to be_complete
    end

    it "rejects a status outside the enum" do
      product = build(:product)
      product.status = "bogus"

      expect(product).not_to be_valid
      expect(product.errors[:status]).to be_present
    end

    it "is independent of the active flag" do
      product = create(:product, :review, active: true)

      expect(product).to be_review
      expect(product).to be_active
    end

    it "translates the status to Portuguese" do
      expect(build(:product, :review).status_label).to eq("Em revisão")
    end
  end

  describe "#gallery" do
    it "puts the main photo first, then the extra ones" do
      product = create(:product)
      product.image.attach(banner_file)
      product.photos.attach(banner_file(fixture: "banner.png"), banner_file(fixture: "banner.png"))

      expect(product.gallery.size).to eq(3)
      expect(product.gallery.first).to eq(product.image.attachment)
    end

    it "is empty without photos" do
      expect(build(:product).gallery).to be_empty
    end
  end

  describe "photos" do
    it "accepts only PNG, JPG or WEBP" do
      product = build(:product)
      product.photos.attach(banner_file(fixture: "banner.gif", type: "image/gif"))

      expect(product).not_to be_valid
      expect(product.errors[:photos]).to include("devem ser imagens PNG, JPG ou WEBP")
    end

    it "takes at most #{Product::MAX_PHOTOS}" do
      product = build(:product)
      product.photos.attach(Array.new(Product::MAX_PHOTOS + 1) { banner_file })

      expect(product).not_to be_valid
      expect(product.errors[:photos]).to include("podem ser no máximo #{Product::MAX_PHOTOS}")
    end
  end
end
