import { Controller } from "@hotwired/stimulus"

// Cross-fades between slides on a timer. Only the current slide can be focused
// or read (the others are inert); the timer holds while the pointer, a finger or
// focus is inside, the button pauses it for good, and it never starts for
// someone who asked the system for reduced motion.
//
// Optional extras, used by the home banner: previous/next buttons, dots
// (`dot` targets, each with a `data-carousel-index-param`), swipe, arrow keys,
// and a `live` region that reads out slide changes only when they are not on
// autoplay.
export default class extends Controller {
  static targets = ["slide", "toggle", "pauseIcon", "playIcon", "dot", "live"]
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

    this.show(this.index + 1)
  }

  next() {
    this.navigate(this.index + 1)
  }

  previous() {
    this.navigate(this.index - 1)
  }

  goTo(event) {
    this.navigate(event.params.index)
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

  keydown(event) {
    if (this.slideTargets.length < 2 || event.altKey || event.ctrlKey || event.metaKey) return

    const keys = { ArrowLeft: () => this.previous(), ArrowRight: () => this.next(),
                   Home: () => this.navigate(0), End: () => this.navigate(this.slideTargets.length - 1) }
    const action = keys[event.key]
    if (!action) return

    event.preventDefault()
    action()
  }

  touchStart(event) {
    this.hold()
    const touch = event.changedTouches[0]
    this.touchOrigin = { x: touch.clientX, y: touch.clientY }
  }

  touchEnd(event) {
    this.held = false
    if (!this.touchOrigin || this.slideTargets.length < 2) return

    const touch = event.changedTouches[0]
    const dx = touch.clientX - this.touchOrigin.x
    const dy = touch.clientY - this.touchOrigin.y
    this.touchOrigin = null
    // A mostly horizontal drag of 40px or more; anything else is a tap or a scroll.
    if (Math.abs(dx) < 40 || Math.abs(dx) < Math.abs(dy)) return

    dx < 0 ? this.next() : this.previous()
  }

  // Someone picked the slide: stop the autoplay until they resume it.
  navigate(index) {
    this.paused = true
    this.renderToggle()
    this.show(index)
  }

  show(index) {
    const count = this.slideTargets.length
    this.index = ((index % count) + count) % count
    this.showCurrent()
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
    this.dotTargets.forEach((dot, i) => dot.setAttribute("aria-current", String(i === this.index)))
  }

  renderToggle() {
    if (this.hasLiveTarget) this.liveTarget.setAttribute("aria-live", this.paused ? "polite" : "off")
    if (!this.hasToggleTarget) return

    this.toggleTarget.setAttribute("aria-label", this.paused ? "Retomar apresentação" : "Pausar apresentação")
    this.pauseIconTarget.classList.toggle("hidden", this.paused)
    this.playIconTarget.classList.toggle("hidden", !this.paused)
  }
}
