import { Controller } from "@hotwired/stimulus"

// Formats a Brazilian phone as it is typed: "(11) 9876-5432" for a landline,
// "(11) 98765-4321" for a mobile, with "+55 " kept when the country code was
// typed. Only digits are read, so pasting "11 98765 4321" works too. The
// server still stores what arrives and reads the digits (ContactHelper).
export default class extends Controller {
  connect() {
    // Values saved before the mask existed ("1199999999") show formatted.
    this.format()
  }

  format() {
    const input = this.element
    const formatted = formatPhone(input.value)
    if (formatted === input.value) return

    // Rewriting the value sends the caret to the end; put it back after the
    // same number of digits, so fixing one in the middle does not jump.
    const focused = document.activeElement === input
    const digitsBefore = input.value.slice(0, input.selectionStart ?? input.value.length).replace(/\D/g, "").length
    input.value = formatted
    if (focused) {
      const caret = caretAfter(formatted, digitsBefore)
      input.setSelectionRange(caret, caret)
    }
  }
}

// Position right after the nth digit of a formatted value (or its end).
function caretAfter(formatted, digits) {
  if (digits === 0) return formatted.search(/\d/) === -1 ? formatted.length : formatted.search(/\d/)

  let seen = 0
  for (let i = 0; i < formatted.length; i++) {
    if (/\d/.test(formatted[i]) && ++seen === digits) return i + 1
  }
  return formatted.length
}

export function formatPhone(value) {
  let digits = value.replace(/\D/g, "")
  let prefix = ""
  if (digits.length > 11 && digits.startsWith("55")) {
    prefix = "+55 "
    digits = digits.slice(2)
  }
  digits = digits.slice(0, 11)
  if (digits.length === 0) return prefix.trim()
  if (digits.length <= 2) return `${prefix}(${digits}`

  const area = digits.slice(0, 2)
  const number = digits.slice(2)
  // Nine digits after the area code is a mobile (5 + 4); up to eight, a landline (4 + 4).
  const split = number.length > 8 ? 5 : 4
  const head = number.slice(0, split)
  const tail = number.slice(split)
  return `${prefix}(${area}) ${head}${tail ? `-${tail}` : ""}`
}
