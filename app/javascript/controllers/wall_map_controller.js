import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["hold", "selection", "overlay", "stage", "viewport", "outlinesButton", "labelsButton", "zoomLabel", "zoomOutButton", "zoomInButton"]

  connect() {
    this.zoom = 1
    this.updateZoom()
  }

  select(event) {
    event.preventDefault()
    const key = event.currentTarget.dataset.holdKey
    this.holdTargets.forEach((hold) => {
      const selected = hold.dataset.holdKey === key
      hold.classList.toggle("is-selected", selected)
      hold.setAttribute("aria-pressed", String(selected))
    })
    this.selectionTarget.textContent = `Selected hold: ${key}`
  }

  toggleOutlines() {
    const visible = this.outlinesButtonTarget.getAttribute("aria-pressed") !== "true"
    this.outlinesButtonTarget.setAttribute("aria-pressed", String(visible))
    this.overlayTarget.classList.toggle("hide-outlines", !visible)
  }

  toggleLabels() {
    const visible = this.labelsButtonTarget.getAttribute("aria-pressed") !== "true"
    this.labelsButtonTarget.setAttribute("aria-pressed", String(visible))
    this.overlayTarget.classList.toggle("show-labels", visible)
  }

  zoomIn() { this.setZoom(this.zoom + 0.5) }
  zoomOut() { this.setZoom(this.zoom - 0.5) }

  resetZoom() {
    this.setZoom(1)
    this.viewportTarget.scrollTo(0, 0)
  }

  setZoom(value) {
    const viewport = this.viewportTarget
    const centerX = (viewport.scrollLeft + viewport.clientWidth / 2) / this.stageTarget.clientWidth
    const centerY = (viewport.scrollTop + viewport.clientHeight / 2) / this.stageTarget.clientHeight
    this.zoom = Math.max(1, Math.min(4, value))
    this.updateZoom()
    viewport.scrollLeft = centerX * this.stageTarget.clientWidth - viewport.clientWidth / 2
    viewport.scrollTop = centerY * this.stageTarget.clientHeight - viewport.clientHeight / 2
  }

  updateZoom() {
    this.stageTarget.style.width = `${this.zoom * 100}%`
    this.zoomLabelTarget.textContent = `${Math.round(this.zoom * 100)}%`
    this.zoomOutButtonTarget.disabled = this.zoom === 1
    this.zoomInButtonTarget.disabled = this.zoom === 4
  }
}
