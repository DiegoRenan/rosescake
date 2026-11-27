require "rails_helper"

RSpec.describe Tag do
  subject { build(:tag) }

  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_uniqueness_of(:name).case_insensitive }
  it { is_expected.to have_many(:products).through(:product_tags) }

  it "squishes the name" do
    expect(create(:tag, name: "  Chá   de bebê ").name).to eq("Chá de bebê")
  end

  it "leaves its products in place when destroyed" do
    tag = create(:tag)
    product = create(:product, tags: [ tag ])

    expect { tag.destroy }.to change(ProductTag, :count).by(-1)
    expect(product.reload.tags).to be_empty
  end
end
