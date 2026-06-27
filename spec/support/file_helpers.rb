module FileHelpers
  def banner_file(fixture: "banner.png", type: "image/png")
    Rack::Test::UploadedFile.new(Rails.root.join("spec/fixtures/files", fixture), type)
  end
end

RSpec.configure do |config|
  config.include FileHelpers
end
