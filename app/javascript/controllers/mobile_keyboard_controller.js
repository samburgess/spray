import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect() {
    this.onViewportChange = () => this.updateInset()
    this.onFocusChange = () => requestAnimationFrame(() => this.updateInset())
    window.visualViewport?.addEventListener("resize", this.onViewportChange)
    window.visualViewport?.addEventListener("scroll", this.onViewportChange)
    window.addEventListener("resize", this.onViewportChange)
    document.addEventListener("focusin", this.onFocusChange)
    document.addEventListener("focusout", this.onFocusChange)
    this.updateInset()
  }

  disconnect() {
    window.visualViewport?.removeEventListener("resize", this.onViewportChange)
    window.visualViewport?.removeEventListener("scroll", this.onViewportChange)
    window.removeEventListener("resize", this.onViewportChange)
    document.removeEventListener("focusin", this.onFocusChange)
    document.removeEventListener("focusout", this.onFocusChange)
    document.documentElement.style.removeProperty("--mobile-keyboard-inset")
  }

  updateInset() {
    const focusedField = document.activeElement?.matches("input:not([type='hidden']), textarea, select")
    const viewport = window.visualViewport
    const obscured = viewport ? window.innerHeight - viewport.height - viewport.offsetTop : 0
    const inset = window.matchMedia("(max-width: 640px)").matches && focusedField && obscured > 100
      ? Math.round(obscured)
      : 0
    document.documentElement.style.setProperty("--mobile-keyboard-inset", `${inset}px`)
  }
}
