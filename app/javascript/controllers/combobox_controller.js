import { Controller } from "@hotwired/stimulus"

// A searchable dropdown over a (hidden) <select>: a button shows the current
// choice, and opening it reveals a search box above the filtered options. The
// select stays the field the form submits; this only writes the chosen value
// back. Matching ignores case and accents, and every typed word has to appear
// somewhere in the label, so "pao ninho" finds "Pão de Ló de Ninho".
export default class extends Controller {
  static targets = ["select", "button", "buttonLabel", "panel", "input", "listbox"]
  static values = { placeholder: { type: String, default: "Selecione…" } }

  connect() {
    this.options = []
    this.selectTarget.querySelectorAll("option").forEach((option) => {
      if (!option.value) return

      this.options.push({
        value: option.value,
        label: option.textContent,
        group: option.parentElement.tagName === "OPTGROUP" ? option.parentElement.label : null,
        search: this.normalize(option.textContent)
      })
    })

    this.matches = []
    this.activeIndex = -1
    this.closeOnOutsideClick = (event) => {
      if (!this.element.contains(event.target)) this.close()
    }
    this.showSelection()
    this.close()
  }

  disconnect() {
    document.removeEventListener("click", this.closeOnOutsideClick)
  }

  toggle() {
    this.panelTarget.hidden ? this.open() : this.close()
  }

  open() {
    this.panelTarget.hidden = false
    this.buttonTarget.setAttribute("aria-expanded", "true")
    this.inputTarget.value = ""
    this.render("")
    this.inputTarget.focus()
    document.addEventListener("click", this.closeOnOutsideClick)
  }

  close() {
    this.panelTarget.hidden = true
    this.buttonTarget.setAttribute("aria-expanded", "false")
    this.inputTarget.removeAttribute("aria-activedescendant")
    document.removeEventListener("click", this.closeOnOutsideClick)
  }

  filter() {
    this.render(this.inputTarget.value)
  }

  navigate(event) {
    switch (event.key) {
      case "ArrowDown":
        event.preventDefault()
        this.activate(Math.min(this.activeIndex + 1, this.matches.length - 1))
        break
      case "ArrowUp":
        event.preventDefault()
        this.activate(Math.max(this.activeIndex - 1, 0))
        break
      case "Enter":
        // Never submit the form from the search box: Enter picks the highlighted option.
        event.preventDefault()
        if (this.matches[this.activeIndex]) this.choose(this.matches[this.activeIndex])
        break
      case "Escape":
        event.preventDefault()
        this.close()
        this.buttonTarget.focus()
        break
    }
  }

  pick(event) {
    const option = this.matches[Number(event.currentTarget.dataset.index)]
    if (option) this.choose(option)
  }

  // private

  choose(option) {
    this.selectTarget.value = option.value
    this.selectTarget.dispatchEvent(new Event("change", { bubbles: true }))
    this.showSelection()
    this.close()
    this.buttonTarget.focus()
  }

  showSelection() {
    const selected = this.selectedOption
    this.buttonLabelTarget.textContent = selected ? selected.label : this.placeholderValue
    this.buttonLabelTarget.classList.toggle("text-stone-400", !selected)
    this.buttonLabelTarget.classList.toggle("text-stone-800", !!selected)
  }

  render(query) {
    const words = this.normalize(query).split(/\s+/).filter(Boolean)
    this.matches = this.options.filter((option) => words.every((word) => option.search.includes(word)))
    this.listboxTarget.replaceChildren()

    if (this.matches.length === 0) {
      const empty = document.createElement("li")
      empty.className = "px-3 py-2 text-sm text-stone-400"
      empty.textContent = "Nenhum resultado"
      this.listboxTarget.append(empty)
    }

    const selectedValue = this.selectTarget.value
    let currentGroup
    this.matches.forEach((option, index) => {
      if (option.group && option.group !== currentGroup) {
        currentGroup = option.group
        const header = document.createElement("li")
        header.setAttribute("role", "presentation")
        header.className = "px-3 pt-2 pb-1 text-xs font-medium uppercase tracking-wide text-stone-400"
        header.textContent = currentGroup
        this.listboxTarget.append(header)
      }

      const item = document.createElement("li")
      item.id = `${this.listboxTarget.id}-${index}`
      item.setAttribute("role", "option")
      item.setAttribute("aria-selected", option.value === selectedValue)
      item.dataset.index = index
      item.dataset.action = "click->combobox#pick mousemove->combobox#hover"
      item.className = "flex items-center justify-between gap-2 px-3 py-2 rounded-lg text-sm text-stone-700 cursor-pointer"

      const text = document.createElement("span")
      text.className = "truncate"
      text.textContent = option.label
      item.append(text)

      if (option.value === selectedValue) {
        item.insertAdjacentHTML("beforeend",
          '<svg class="size-4 shrink-0 text-rose-600" viewBox="0 0 20 20" fill="currentColor" aria-hidden="true">' +
          '<path fill-rule="evenodd" d="M16.7 5.3a1 1 0 0 1 0 1.4l-7.5 7.5a1 1 0 0 1-1.4 0l-3.5-3.5a1 1 0 1 1 1.4-1.4l2.8 2.8 6.8-6.8a1 1 0 0 1 1.4 0Z" clip-rule="evenodd"/></svg>')
      }
      this.listboxTarget.append(item)
    })

    this.activate(this.matches.length > 0 ? 0 : -1)
  }

  hover(event) {
    const index = Number(event.currentTarget.dataset.index)
    if (index !== this.activeIndex) this.activate(index, { scroll: false })
  }

  activate(index, { scroll = true } = {}) {
    this.activeIndex = index
    this.listboxTarget.querySelectorAll("[role=option]").forEach((item) => {
      const active = Number(item.dataset.index) === index
      item.classList.toggle("bg-stone-100", active)
      if (active) {
        if (scroll) item.scrollIntoView({ block: "nearest" })
        this.inputTarget.setAttribute("aria-activedescendant", item.id)
      }
    })
    if (index < 0) this.inputTarget.removeAttribute("aria-activedescendant")
  }

  get selectedOption() {
    return this.options.find((option) => option.value === this.selectTarget.value)
  }

  normalize(text) {
    return text.normalize("NFD").replace(/\p{Diacritic}/gu, "").toLowerCase()
  }
}
