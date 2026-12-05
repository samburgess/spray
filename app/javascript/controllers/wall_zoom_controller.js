import { Controller } from "@hotwired/stimulus"

const MAX_ZOOM = 6

export default class extends Controller {
  static targets = ["stage", "content", "zoomIn", "zoomOut"]

  connect() {
    this.scale = 1
    this.x = 0
    this.y = 0
    this.pointers = new Map()
    this.suppressClick = false
    this.onWheel = (event) => {
      if (event.target.closest(".wall-zoom-controls")) return
      event.preventDefault()
      const delta = event.deltaY * (event.deltaMode === 1 ? 16 : event.deltaMode === 2 ? this.stageTarget.clientHeight : 1)
      this.zoomAt(this.scale * Math.exp(-delta * 0.002), this.localPoint(event))
    }
    this.onClick = (event) => {
      if (this.suppressClick && event.detail !== 0 && !event.target.closest(".wall-zoom-controls")) {
        event.preventDefault()
        event.stopImmediatePropagation()
      }
    }
    this.stageTarget.addEventListener("wheel", this.onWheel, { passive: false })
    this.stageTarget.addEventListener("click", this.onClick, true)
    this.resizeObserver = new ResizeObserver(() => this.render())
    this.resizeObserver.observe(this.stageTarget)
    this.resizeObserver.observe(this.contentTarget)
    this.render()
  }

  disconnect() {
    this.stageTarget.removeEventListener("wheel", this.onWheel)
    this.stageTarget.removeEventListener("click", this.onClick, true)
    this.resizeObserver.disconnect()
    this.pointers.clear()
  }

  zoomIn() { this.zoomAt(this.scale * 1.25) }
  zoomOut() { this.zoomAt(this.scale / 1.25) }
  reset() { this.zoomAt(1) }

  localPoint(event) {
    const rect = this.stageTarget.getBoundingClientRect()
    return { x: event.clientX - rect.left - this.stageTarget.clientLeft, y: event.clientY - rect.top - this.stageTarget.clientTop }
  }

  zoomAt(scale, point = { x: this.stageTarget.clientWidth / 2, y: this.stageTarget.clientHeight / 2 }) {
    const nextScale = Math.max(1, Math.min(MAX_ZOOM, scale))
    const ratio = nextScale / this.scale
    this.x = point.x - (point.x - this.x) * ratio
    this.y = point.y - (point.y - this.y) * ratio
    this.scale = nextScale
    this.render()
  }

  pointerDown(event) {
    if (event.button !== 0 || event.target.closest(".wall-zoom-controls")) return
    if (this.pointers.size === 0) this.suppressClick = false
    this.pointers.set(event.pointerId, this.localPoint(event))
    if (this.pointers.size > 1) this.suppressClick = true
    this.startGesture()
  }

  startGesture() {
    const points = [...this.pointers.values()]
    this.gesture = points.length ? {
      center: this.center(points), distance: this.distance(points),
      scale: this.scale, x: this.x, y: this.y
    } : null
  }

  center(points) {
    return { x: points.reduce((sum, p) => sum + p.x, 0) / points.length, y: points.reduce((sum, p) => sum + p.y, 0) / points.length }
  }

  distance(points) {
    return points.length > 1 ? Math.hypot(points[0].x - points[1].x, points[0].y - points[1].y) : 0
  }

  pointerMove(event) {
    if (!this.pointers.has(event.pointerId)) return
    this.pointers.set(event.pointerId, this.localPoint(event))
    const points = [...this.pointers.values()]
    const center = this.center(points)
    const gesture = this.gesture
    const dx = center.x - gesture.center.x
    const dy = center.y - gesture.center.y
    if (!this.suppressClick && Math.hypot(dx, dy) < 5) return
    this.suppressClick = true
    this.stageTarget.setPointerCapture(event.pointerId)
    this.stageTarget.classList.add("is-panning")
    const factor = points.length > 1 && gesture.distance > 0 ? this.distance(points) / gesture.distance : 1
    this.scale = Math.max(1, Math.min(MAX_ZOOM, gesture.scale * factor))
    const ratio = this.scale / gesture.scale
    this.x = center.x - (gesture.center.x - gesture.x) * ratio
    this.y = center.y - (gesture.center.y - gesture.y) * ratio
    this.render()
  }

  pointerEnd(event) {
    // Touch capture can transfer from a hold to the viewport while dragging.
    if (event.type === "lostpointercapture" && event.target !== this.stageTarget) return
    if (!this.pointers.delete(event.pointerId)) return
    if (event.type === "pointercancel") this.suppressClick = true
    if (this.stageTarget.hasPointerCapture(event.pointerId)) this.stageTarget.releasePointerCapture(event.pointerId)
    this.startGesture()
    if (!this.pointers.size) this.stageTarget.classList.remove("is-panning")
  }

  keydown(event) {
    if (event.target !== this.stageTarget) return
    const moves = { ArrowLeft: [50, 0], ArrowRight: [-50, 0], ArrowUp: [0, 50], ArrowDown: [0, -50] }
    if (event.key === "+" || event.key === "=") this.zoomIn()
    else if (event.key === "-") this.zoomOut()
    else if (event.key === "0") this.reset()
    else if (moves[event.key]) {
      this.x += moves[event.key][0]
      this.y += moves[event.key][1]
      this.render()
    } else return
    event.preventDefault()
  }

  render() {
    const mobile = window.matchMedia("(max-width: 640px)").matches
    this.stageTarget.style.height = mobile && this.scale > 1 ? `${this.contentTarget.offsetHeight * this.scale}px` : ""
    this.x = Math.min(0, Math.max(this.stageTarget.clientWidth - this.contentTarget.offsetWidth * this.scale, this.x))
    this.y = Math.min(0, Math.max(this.stageTarget.clientHeight - this.contentTarget.offsetHeight * this.scale, this.y))
    this.contentTarget.style.transform = `translate(${this.x}px, ${this.y}px) scale(${this.scale})`
    this.stageTarget.classList.toggle("is-zoomed", this.scale > 1)
    this.zoomInTarget.disabled = this.scale >= MAX_ZOOM
    this.zoomOutTarget.disabled = this.scale <= 1
    this.dispatch("change")
  }
}
