import { Controller } from "@hotwired/stimulus"

// Shows or hides a section from a button (the add-item form on a product).
// Opening moves focus to the first field; the button label follows the state.
export default class extends Controller {
  static targets = ["panel", "button"]
  static values = { openLabel: String, closedLabel: String }

  toggle() {
    const opening = this.panelTarget.classList.contains("hidden")
    this.panelTarget.classList.toggle("hidden", !opening)
    this.buttonTarget.setAttribute("aria-expanded", String(opening))
    this.buttonTarget.textContent = opening ? this.openLabelValue : this.closedLabelValue
    if (!opening) return

    this.panelTarget.querySelector("input:not([type=hidden]), select, textarea")?.focus()
    this.panelTarget.scrollIntoView({ behavior: "smooth", block: "nearest" })
  }
}
