import { Controller } from "@hotwired/stimulus"

// Carrinho lateral. Abre pelo botão do topo e ao adicionar um produto; fecha no
// Esc, no fundo escurecido e ao navegar (o cache do Turbo guardaria aberto).
// Enquanto aberto, o foco fica no painel e, ao fechar, volta para onde estava.
export default class extends Controller {
  static targets = ["panel", "backdrop", "close", "button"]

  connect() {
    this.beforeCache = () => this.close()
    document.addEventListener("turbo:before-cache", this.beforeCache)
  }

  disconnect() {
    document.removeEventListener("turbo:before-cache", this.beforeCache)
    clearTimeout(this.hideTimer)
    document.body.style.overflow = ""
  }

  open(event) {
    // Reabrir logo após fechar: o timer do fechamento esconderia o painel.
    clearTimeout(this.hideTimer)
    // Guarda quem abriu, para devolver o foco ao fechar. Ao adicionar, o Turbo
    // desativa o "Adicionar" durante o envio e o foco cai no body: aí quem
    // abriu é o botão do formulário que disparou o evento.
    const active = document.activeElement
    if (!this.panelTarget.contains(active)) {
      this.returnFocusTo = active === document.body ? event?.target?.querySelector?.("[type=submit]") : active
    }

    this.backdropTarget.classList.remove("hidden")
    this.panelTarget.classList.remove("hidden")
    requestAnimationFrame(() => this.panelTarget.classList.remove("translate-x-full"))
    this.buttonTarget.setAttribute("aria-expanded", "true")
    document.body.style.overflow = "hidden"
    this.closeTarget.focus()
  }

  close() {
    if (this.panelTarget.classList.contains("translate-x-full")) return

    this.panelTarget.classList.add("translate-x-full")
    this.backdropTarget.classList.add("hidden")
    this.buttonTarget.setAttribute("aria-expanded", "false")
    document.body.style.overflow = ""
    this.hideTimer = setTimeout(() => this.panelTarget.classList.add("hidden"), 300)

    const target = this.returnFocusTo?.isConnected ? this.returnFocusTo : this.buttonTarget
    target.focus()
    this.returnFocusTo = null
  }

  // Tab no último elemento volta ao primeiro, e Shift+Tab no primeiro vai ao
  // último. Escuta na janela porque o foco pode ter saído do painel; a lista é
  // refeita a cada vez porque os itens mudam por Turbo Stream.
  trapFocus(event) {
    if (event.key !== "Tab" || this.panelTarget.classList.contains("translate-x-full")) return

    const focusable = [...this.panelTarget.querySelectorAll("a[href], button:not([disabled]), input:not([disabled]), [tabindex]:not([tabindex='-1'])")]
    if (focusable.length === 0) return

    const first = focusable[0]
    const last = focusable[focusable.length - 1]
    // Depois do "+" ou "−" o stream troca a lista e o botão focado vai junto:
    // o foco fica fora do painel.
    if (!this.panelTarget.contains(document.activeElement)) {
      event.preventDefault()
      first.focus()
    } else if (event.shiftKey && document.activeElement === first) {
      event.preventDefault()
      last.focus()
    } else if (!event.shiftKey && document.activeElement === last) {
      event.preventDefault()
      first.focus()
    }
  }
}
