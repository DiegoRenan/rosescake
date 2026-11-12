FactoryBot.define do
  factory :banner_slide do
    sequence(:title) { |n| "Slide #{n}" }
    subtitle { "Bolos confeitados sob encomenda." }
    active { true }

    after(:build) do |slide|
      slide.desktop_image.attach(io: File.open(Rails.root.join("spec/fixtures/files/banner.png")),
                                 filename: "banner.png", content_type: "image/png")
    end
  end
end
