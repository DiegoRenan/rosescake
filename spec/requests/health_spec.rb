require "rails_helper"

RSpec.describe "Health", type: :request do
  describe "GET /up" do
    def stub_revision(value)
      allow(ENV).to receive(:fetch).and_call_original
      allow(ENV).to receive(:fetch).with("KAMAL_VERSION", nil).and_return(value)
    end

    it "returns 200 with the application version" do
      get "/up"

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to include("status" => "up", "version" => Rosescake::VERSION)
    end

    it "reports the revision Kamal deployed" do
      stub_revision("abc1234")

      get "/up"

      expect(response.parsed_body["revision"]).to eq("abc1234")
    end

    it "returns a null revision outside Kamal" do
      stub_revision(nil)

      get "/up"

      expect(response.parsed_body).to include("revision" => nil)
    end
  end
end
