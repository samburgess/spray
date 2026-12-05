import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect() {
    this.screenWidth = window.innerWidth
    this.layoutHeight = window.innerHeight
    this.wallHeight = window.visualViewport?.height || window.innerHeight
    this.setWallHeight()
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
    clearTimeout(this.focusScrollTimer)
    window.visualViewport?.removeEventListener("resize", this.onViewportChange)
    window.visualViewport?.removeEventListener("scroll", this.onViewportChange)
    window.removeEventListener("resize", this.onViewportChange)
    document.removeEventListener("focusin", this.onFocusChange)
    document.removeEventListener("focusout", this.onFocusChange)
    document.documentElement.style.removeProperty("--mobile-keyboard-inset")
    document.documentElement.style.removeProperty("--wall-viewport-height")
  }

  setWallHeight() {
    if (window.matchMedia("(max-width: 640px)").matches) {
      document.documentElement.style.setProperty("--wall-viewport-height", `${Math.round(this.wallHeight)}px`)
    } else {
      document.documentElement.style.removeProperty("--wall-viewport-height")
    }
  }

  updateInset() {
    if (window.innerWidth !== this.screenWidth) {
      this.screenWidth = window.innerWidth
      this.layoutHeight = window.innerHeight
      this.wallHeight = window.visualViewport?.height || window.innerHeight
      this.setWallHeight()
    }
    const focusedField = document.activeElement?.matches("input:not([type='hidden']), textarea, select")
    const viewport = window.visualViewport
    const obscured = viewport ? this.layoutHeight - viewport.height - viewport.offsetTop : 0
    const inset = window.matchMedia("(max-width: 640px)").matches && focusedField && obscured > 100
      ? Math.round(obscured)
      : 0
    document.documentElement.style.setProperty("--mobile-keyboard-inset", `${inset}px`)
    clearTimeout(this.focusScrollTimer)
    if (inset) this.focusScrollTimer = setTimeout(() => {
      if (document.activeElement?.matches("input:not([type='hidden']), textarea, select")) {
        this.scrollFocusedFieldIntoView(document.activeElement, window.visualViewport)
      }
    }, 220)
  }

  scrollFocusedFieldIntoView(field, viewport) {
    const scrollArea = field.closest?.(".drawer-form, .drawer-list-scroll")
    if (!scrollArea) return
    const rect = field.getBoundingClientRect()
    const visibleTop = viewport.offsetTop + 12
    const visibleBottom = viewport.offsetTop + viewport.height - 12
    if (rect.bottom > visibleBottom) {
      scrollArea.scrollTop += rect.bottom - visibleBottom
    } else if (rect.top < visibleTop) {
      scrollArea.scrollTop -= visibleTop - rect.top
    }
  }
}
