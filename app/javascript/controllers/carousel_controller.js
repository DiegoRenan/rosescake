import { Controller } from "@hotwired/stimulus"

// Cross-fades between slides on a timer.
export default class extends Controller {
  static targets = ["slide"]
  static values = { interval: { type: Number, default: 5000 } }

  connect() {
    this.index = 0
    this.showCurrent()
    if (this.slideTargets.length > 1) {
      this.timer = setInterval(() => this.next(), this.intervalValue)
    }
  }

  disconnect() {
    clearInterval(this.timer)
  }

  next() {
    this.index = (this.index + 1) % this.slideTargets.length
    this.showCurrent()
  }

  showCurrent() {
    this.slideTargets.forEach((slide, i) => {
      const active = i === this.index
      slide.classList.toggle("opacity-100", active)
      slide.classList.toggle("opacity-0", !active)
      slide.classList.toggle("pointer-events-none", !active)
    })
  }
}
