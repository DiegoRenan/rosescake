import { Controller } from "@hotwired/stimulus"

// Alterna entre o tema padrão e o escuro. A troca na tela é imediata; o
// servidor guarda a escolha no cookie e na conta de quem estiver logado.
export default class extends Controller {
  static values = { url: String }

  connect() {
    this.sync()
  }

  toggle() {
    const theme = this.dark ? "light" : "dark"
    document.documentElement.dataset.theme = theme
    this.sync()
    this.save(theme)
  }

  sync() {
    this.element.setAttribute("aria-pressed", String(this.dark))
  }

  save(theme) {
    fetch(this.urlValue, {
      method: "PATCH",
      headers: { "X-CSRF-Token": document.querySelector("meta[name='csrf-token']")?.content },
      body: new URLSearchParams({ theme })
    })
  }

  get dark() {
    return document.documentElement.dataset.theme === "dark"
  }
}
