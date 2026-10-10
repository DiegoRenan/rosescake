import { Controller } from "@hotwired/stimulus"

// Menu no celular (painel admin e loja): abre o drawer com a mesma navegação
// da versão desktop.
// Fecha no Esc, no fundo escurecido e ao navegar (Turbo troca o body, mas o
// cache de página guardaria o menu aberto).
export default class extends Controller {
  static targets = ["panel", "backdrop", "button"]

  connect() {
    this.beforeCache = () => this.close()
    document.addEventListener("turbo:before-cache", this.beforeCache)
  }

  disconnect() {
    document.removeEventListener("turbo:before-cache", this.beforeCache)
    document.body.style.overflow = ""
  }

  open() {
    this.backdropTarget.classList.remove("hidden")
    this.panelTarget.classList.remove("hidden")
    requestAnimationFrame(() => this.panelTarget.classList.remove("-translate-x-full"))
    this.buttonTarget.setAttribute("aria-expanded", "true")
    document.body.style.overflow = "hidden"
    this.panelTarget.querySelector("a, button")?.focus()
  }

  close() {
    if (this.panelTarget.classList.contains("hidden")) return

    this.panelTarget.classList.add("-translate-x-full")
    this.backdropTarget.classList.add("hidden")
    this.buttonTarget.setAttribute("aria-expanded", "false")
    document.body.style.overflow = ""
    setTimeout(() => this.panelTarget.classList.add("hidden"), 200)
    this.buttonTarget.focus()
  }
}
