class AddContactChannelsToSiteSettings < ActiveRecord::Migration[8.1]
  def change
    # The shop footer linked to bare wa.me/, instagram.com/ and facebook.com/.
    # Blank means the footer leaves that channel out.
    add_column :site_settings, :whatsapp, :string
    add_column :site_settings, :instagram, :string
    add_column :site_settings, :facebook_url, :string
  end
end
