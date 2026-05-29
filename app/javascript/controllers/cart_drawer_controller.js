import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["panel", "backdrop"]

  open() {
    this.backdropTarget.classList.remove("hidden")
    this.panelTarget.classList.remove("hidden")
    requestAnimationFrame(() => {
      this.panelTarget.classList.remove("translate-x-full")
    })
    document.body.style.overflow = "hidden"
  }

  close() {
    this.panelTarget.classList.add("translate-x-full")
    this.backdropTarget.classList.add("hidden")
    document.body.style.overflow = ""
    setTimeout(() => {
      this.panelTarget.classList.add("hidden")
    }, 300)
  }
}
