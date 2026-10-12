import { Controller } from "@hotwired/stimulus"

// A side panel like the shop's cart, opened from a button. Closes on Esc, on
// the backdrop and before Turbo caches the page (it would come back open).
// While open, focus stays in the panel and returns to the button on close.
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

  open() {
    // Reopening right after closing: the close timer would hide the panel.
    clearTimeout(this.hideTimer)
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
    this.buttonTarget.focus()
  }

  // Tab past the last element wraps to the first, Shift+Tab the other way.
  trapFocus(event) {
    if (event.key !== "Tab" || this.panelTarget.classList.contains("translate-x-full")) return

    const focusable = [...this.panelTarget.querySelectorAll("a[href], button:not([disabled])")]
    if (focusable.length === 0) return

    const first = focusable[0]
    const last = focusable[focusable.length - 1]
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
