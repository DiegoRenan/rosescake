require "rails_helper"

RSpec.describe Recipes::MarkIncomplete do
  let(:recipe) { create(:recipe) }

  it "marks the recipe incomplete and returns it" do
    result = described_class.call(recipe: recipe)

    expect(result.recipe).to eq(recipe)
    expect(recipe.reload).to be_incomplete
  end

  it "enqueues the cascade with the recipe id" do
    described_class.call(recipe: recipe)

    expect(RecipeStatusCascadeJob).to have_been_enqueued.with(recipe.id).once
  end

  it "enqueues nothing and leaves the status when the update fails" do
    recipe.name = nil

    expect { described_class.call(recipe: recipe) }.to raise_error(ActiveRecord::RecordInvalid)

    expect(RecipeStatusCascadeJob).not_to have_been_enqueued
    expect(recipe.reload).to be_complete
  end
end
