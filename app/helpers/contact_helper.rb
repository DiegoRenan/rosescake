module ContactHelper
  # Phones come typed by visitors ("(11) 98765-4321", "+55 11 98765-4321"), so
  # the links work off the digits alone.
  def phone_digits(phone)
    phone.to_s.gsub(/\D/, "")
  end

  # A number typed with the country code dials as international (+55…); one
  # without dials as typed.
  def tel_url(phone)
    digits = phone_digits(phone)
    digits.length > 11 ? "tel:+#{digits}" : "tel:#{digits}"
  end

  # wa.me wants the number with the country code. A Brazilian number without it
  # (DDD + 8 or 9 digits) gets 55; anything too short to be a phone gets no link.
  def whatsapp_url(phone)
    digits = phone_digits(phone)
    return if digits.length < 10

    digits = "55#{digits}" if digits.length <= 11
    "https://wa.me/#{digits}"
  end
end
