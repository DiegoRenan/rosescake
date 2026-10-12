import { Controller } from "@hotwired/stimulus"

// A−/A+ do tamanho das letras. A troca na tela é imediata (data-font-size no
// <html>); o servidor guarda a escolha no cookie e na conta de quem está logado.
// A barra do topo e o menu têm cada um o seu controle: os dois se acertam pelo
// evento `font-size:changed`.
export default class extends Controller {
  static targets = ["decrease", "increase", "current"]
  static values = { url: String, sizes: Array, labels: Object }

  connect() {
    this.sync()
  }

  increase() {
    this.step(1)
  }

  decrease() {
    this.step(-1)
  }

  step(by) {
    const size = this.sizesValue[this.index + by]
    if (!size) return

    document.documentElement.dataset.fontSize = size
    this.save(size)
    this.dispatch("changed", { target: window })
  }

  sync() {
    this.decreaseTarget.setAttribute("aria-disabled", String(this.index <= 0))
    this.increaseTarget.setAttribute("aria-disabled", String(this.index >= this.sizesValue.length - 1))
    this.currentTarget.textContent = this.labelsValue[this.sizesValue[this.index]]
  }

  save(size) {
    fetch(this.urlValue, {
      method: "PATCH",
      headers: { "X-CSRF-Token": document.querySelector("meta[name='csrf-token']")?.content },
      body: new URLSearchParams({ font_size: size })
    })
  }

  get index() {
    return Math.max(this.sizesValue.indexOf(document.documentElement.dataset.fontSize), 0)
  }
}
