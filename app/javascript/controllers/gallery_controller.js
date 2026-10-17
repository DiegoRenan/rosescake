import { Controller } from "@hotwired/stimulus"

// The product page gallery. A thumbnail shows its photo on click or hover, as
// in shop sites; the photo opens a dialog with it at full size, where the
// arrows (buttons or keys) step through the rest.
export default class extends Controller {
  static targets = ["thumb", "slide", "dialog", "full", "counter"]

  connect() {
    this.index = 0
    this.render()
  }

  select(event) {
    this.show(Number(event.currentTarget.dataset.index))
  }

  open() {
    this.dialogTarget.showModal()
  }

  close() {
    this.dialogTarget.close()
  }

  next() {
    this.show(this.index + 1)
  }

  previous() {
    this.show(this.index - 1)
  }

  // The content fills the dialog, so a click that lands on the dialog itself
  // came from the backdrop.
  backdrop(event) {
    if (event.target === this.dialogTarget) this.close()
  }

  key(event) {
    if (event.key === "ArrowRight") this.next()
    if (event.key === "ArrowLeft") this.previous()
  }

  show(index) {
    const count = this.slideTargets.length
    this.index = (index + count) % count
    this.render()
  }

  render() {
    this.slideTargets.forEach((slide, i) => slide.classList.toggle("hidden", i !== this.index))
    this.fullTargets.forEach((full, i) => full.classList.toggle("hidden", i !== this.index))
    this.thumbTargets.forEach((thumb, i) => {
      const current = i === this.index
      thumb.setAttribute("aria-current", String(current))
      thumb.classList.toggle("border-rose-500", current)
      thumb.classList.toggle("border-transparent", !current)
    })
    if (this.hasCounterTarget) {
      this.counterTarget.textContent = `${this.index + 1} de ${this.slideTargets.length}`
    }
  }
}
