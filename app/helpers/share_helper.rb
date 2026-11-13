# Sharing the shop: the links of the "Compartilhar" menu and the Open Graph tags
# that decide how a shared link looks (title, description, picture) in WhatsApp,
# Facebook, Telegram and the like.
module ShareHelper
  DEFAULT_DESCRIPTION = "Bolos confeitados e buffet de almoço e jantar para aniversários, casamentos e eventos. " \
                        "Encomende online.".freeze

  # Networks with a web share address. Instagram has none: on a phone the native
  # share sheet (navigator.share) reaches it, elsewhere the link is copied.
  def share_links(url:, text:)
    encoded_url = ERB::Util.url_encode(url)
    encoded_text = ERB::Util.url_encode(text)
    [
      [ "WhatsApp", "https://wa.me/?text=#{ERB::Util.url_encode("#{text} #{url}")}" ],
      [ "Facebook", "https://www.facebook.com/sharer/sharer.php?u=#{encoded_url}" ],
      [ "X (Twitter)", "https://x.com/intent/post?text=#{encoded_text}&url=#{encoded_url}" ],
      [ "Telegram", "https://t.me/share/url?url=#{encoded_url}&text=#{encoded_text}" ],
      [ "E-mail", "mailto:?subject=#{ERB::Util.url_encode(text)}&body=#{ERB::Util.url_encode("#{text}\n#{url}")}" ]
    ]
  end

  def share_description
    content_for(:description).presence || DEFAULT_DESCRIPTION
  end

  # An absolute address for the picture of the preview (crawlers need one). The
  # page can set its own with `content_for :og_image`; otherwise the shop logo.
  def share_image_url
    content_for(:og_image).presence || begin
      logo = SiteSetting.instance.logo
      absolute_attachment_url(logo, resize_to_limit: [ 1200, 630 ]) if logo.attached?
    end
  end

  def absolute_attachment_url(attachment, **transformations)
    "#{request.base_url}#{url_for(attachment.variant(**transformations))}"
  end

  # The address without the query string, so a filtered list shares as the list.
  def canonical_url
    "#{request.base_url}#{request.path}"
  end
end
