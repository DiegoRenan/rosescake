import { Controller } from "@hotwired/stimulus"

// The "Compartilhar" menu is a <details>: with no JavaScript it opens and shows
// the links. Here it gets better: where the browser has the native share sheet
// (phones, some desktops) a click opens it instead, so the person picks any app
// they have, a contact or their own feed, Instagram included. Elsewhere the menu
// opens as usual and also offers "Copiar link".
export default class extends Controller {
  static targets = ["status"]
  static values = { url: String, title: String, text: String }

  open(event) {
    if (!navigator.share) return

    event.preventDefault()
    // Cancelling the sheet rejects the promise; that is not an error to show.
    navigator.share({ title: this.titleValue, text: this.textValue, url: this.urlValue }).catch(() => {})
  }

  async copy() {
    try {
      await navigator.clipboard.writeText(this.urlValue)
      this.announce("Link copiado!")
    } catch {
      this.announce("Não foi possível copiar. Selecione o endereço na barra do navegador.")
    }
  }

  close() {
    this.element.open = false
  }

  closeOnOutsideClick(event) {
    if (this.element.open && !this.element.contains(event.target)) this.close()
  }

  announce(message) {
    this.statusTarget.textContent = message
    clearTimeout(this.timer)
    this.timer = setTimeout(() => { this.statusTarget.textContent = "" }, 3000)
  }

  disconnect() {
    clearTimeout(this.timer)
  }
}
