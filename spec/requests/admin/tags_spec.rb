require "rails_helper"

RSpec.describe "Admin::Tags" do
  let(:turbo_stream) { { "Accept" => "text/vnd.turbo-stream.html, text/html, application/xhtml+xml" } }

  it "asks a visitor to sign in as admin" do
    get admin_tags_path

    expect(response).to redirect_to(new_admin_user_session_path)
  end

  context "with an admin session" do
    before { sign_in create(:admin_user) }

    describe "GET /admin/tags" do
      it "lists the tags with how many products on the list have each" do
        wedding = create(:tag, name: "Casamento")
        create(:product, tags: [ wedding ])
        create(:product, tags: [ wedding ], active: false)
        create(:product, tags: [ wedding ], archived_at: Time.current)
        create(:tag, name: "Aniversário")

        get admin_tags_path

        rows = Nokogiri::HTML(response.body).css("tbody tr")
        expect(rows.map { |row| row.css("td").first(2).map { |cell| cell.text.strip } })
          .to eq([ [ "Aniversário", "0" ], [ "Casamento", "2" ] ])
      end

      it "warns how many products lose a tag before removing it" do
        create_list(:product, 2, tags: [ create(:tag, name: "Casamento") ])
        create(:tag, name: "Sobremesa")

        get admin_tags_path

        confirmations = Nokogiri::HTML(response.body).css("tbody [data-turbo-confirm]")
        expect(confirmations.map { |node| node["data-turbo-confirm"] })
          .to eq([ "Remover a tag Casamento? Ela sairá de 2 produtos.", "Remover a tag Sobremesa?" ])
      end

      it "says there is none yet" do
        get admin_tags_path

        expect(response.body).to include("Nenhuma tag cadastrada.")
      end

      it "is offered in the menu" do
        get admin_tags_path

        current = Nokogiri::HTML(response.body).css("#admin-mobile-nav a[aria-current='page']")
        expect(current.map { |link| link["href"] }).to eq([ admin_tags_path ])
      end
    end

    describe "GET the forms" do
      it "renders the new and edit screens" do
        get new_admin_tag_path
        expect(response).to have_http_status(:success)

        get edit_admin_tag_path(create(:tag, name: "Sobremesa"))
        expect(Nokogiri::HTML(response.body).at_css("#tag_name")["value"]).to eq("Sobremesa")
      end
    end

    describe "POST /admin/tags" do
      it "creates a tag from its own screen" do
        expect {
          post admin_tags_path, params: { tag: { name: "Casamento" } }, headers: turbo_stream
        }.to change(Tag, :count).by(1)

        expect(response).to redirect_to(admin_tags_path)
      end

      it "re-renders with errors for a duplicated name" do
        create(:tag, name: "Casamento")

        post admin_tags_path, params: { tag: { name: "casamento" } }

        expect(response).to have_http_status(:unprocessable_entity)
      end

      context "from the product form dialog" do
        it "adds the new tag, already ticked, without touching the others" do
          post admin_tags_path, params: { inline: 1, tag: { name: "Casamento" } }, headers: turbo_stream

          expect(response).to have_http_status(:success)
          expect(response.media_type).to eq("text/vnd.turbo-stream.html")

          streams = Nokogiri::HTML(response.body).css("turbo-stream")
          expect(streams.map { |stream| [ stream["action"], stream["target"] ] })
            .to eq([ [ "append", "product_tag_options" ], [ "replace", "new_tag_form" ] ])

          option = Nokogiri::HTML(streams.first.at_css("template").inner_html)
          checkbox = option.at_css("input[type=checkbox][name='product[tag_ids][]']")
          expect(checkbox["value"]).to eq(Tag.last.id.to_s)
          expect(checkbox["checked"]).to eq("checked")
          expect(option.text.strip).to eq("Casamento")
          expect(response.body).to include('data-saved="true"')
        end

        it "keeps the dialog open with the errors when the name is invalid" do
          post admin_tags_path, params: { inline: 1, tag: { name: "" } }, headers: turbo_stream

          expect(response).to have_http_status(:unprocessable_entity)
          streams = Nokogiri::HTML(response.body).css("turbo-stream")
          expect(streams.map { |stream| stream["target"] }).to eq(%w[new_tag_form])
          expect(response.body).not_to include('data-saved="true"')
        end
      end
    end

    describe "PATCH /admin/tags/:id" do
      it "renames a tag" do
        tag = create(:tag, name: "Casamentos")

        patch admin_tag_path(tag), params: { tag: { name: "Casamento" } }

        expect(response).to redirect_to(admin_tags_path)
        expect(tag.reload.name).to eq("Casamento")
      end

      it "re-renders with errors for a blank name" do
        tag = create(:tag)

        patch admin_tag_path(tag), params: { tag: { name: "" } }

        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    describe "DELETE /admin/tags/:id" do
      it "removes the tag and keeps the products that had it" do
        tag = create(:tag)
        product = create(:product, tags: [ tag ])

        expect { delete admin_tag_path(tag) }.to change(Tag, :count).by(-1)

        expect(response).to redirect_to(admin_tags_path)
        expect(product.reload.tags).to be_empty
      end
    end
  end
end
