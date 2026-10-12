import { Controller } from "@hotwired/stimulus"

// Cross-fades between slides on a timer. Only the current slide can be focused
// or read (the others are inert); the timer holds while the pointer or focus is
// inside, the button pauses it for good, and it never starts for someone who
// asked the system for reduced motion.
export default class extends Controller {
  static targets = ["slide", "toggle", "pauseIcon", "playIcon"]
  static values = { interval: { type: Number, default: 5000 } }

  connect() {
    this.index = 0
    this.held = false
    this.paused = window.matchMedia("(prefers-reduced-motion: reduce)").matches
    this.showCurrent()
    this.renderToggle()
    if (this.slideTargets.length > 1) {
      this.timer = setInterval(() => this.tick(), this.intervalValue)
    }
  }

  disconnect() {
    clearInterval(this.timer)
  }

  tick() {
    if (this.paused || this.held) return

    this.index = (this.index + 1) % this.slideTargets.length
    this.showCurrent()
  }

  // Pointer or focus inside: someone may be about to tap the current slide.
  hold() {
    this.held = true
  }

  release(event) {
    if (event.type === "focusout" && this.element.contains(event.relatedTarget)) return

    this.held = false
  }

  toggle() {
    this.paused = !this.paused
    this.renderToggle()
  }

  showCurrent() {
    this.slideTargets.forEach((slide, i) => {
      const active = i === this.index
      slide.classList.toggle("opacity-100", active)
      slide.classList.toggle("opacity-0", !active)
      slide.classList.toggle("pointer-events-none", !active)
      slide.inert = !active
      slide.setAttribute("aria-hidden", String(!active))
    })
  }

  renderToggle() {
    if (!this.hasToggleTarget) return

    this.toggleTarget.setAttribute("aria-label", this.paused ? "Retomar apresentação" : "Pausar apresentação")
    this.pauseIconTarget.classList.toggle("hidden", this.paused)
    this.playIconTarget.classList.toggle("hidden", !this.paused)
  }
}
