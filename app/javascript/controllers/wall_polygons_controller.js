import { Controller } from "@hotwired/stimulus"

const SVG_NS = "http://www.w3.org/2000/svg"

export default class extends Controller {
  static targets = ["svg", "toolbar", "status", "save"]
  static values = { urlTemplate: String, createUrl: String, width: Number, height: Number }

  connect() {
    this.active = false
    this.drag = null
    this.onPointerMove = (event) => this.pointerMove(event)
    this.onPointerEnd = (event) => this.pointerEnd(event)
    this.onKeydown = (event) => { if (event.key === "Escape" && this.active) this.cancel() }
    window.addEventListener("pointermove", this.onPointerMove)
    window.addEventListener("pointerup", this.onPointerEnd)
    window.addEventListener("pointercancel", this.onPointerEnd)
    document.addEventListener("keydown", this.onKeydown)
  }

  disconnect() {
    window.removeEventListener("pointermove", this.onPointerMove)
    window.removeEventListener("pointerup", this.onPointerEnd)
    window.removeEventListener("pointercancel", this.onPointerEnd)
    document.removeEventListener("keydown", this.onKeydown)
  }

  start() { this.startMode("edit") }
  add() { this.startMode("add") }

  startMode(mode) {
    if (this.active) return
    this.active = true
    this.mode = mode
    this.points = []
    this.element.classList.add("is-polygon-editing")
    this.toolbarTarget.hidden = false
    this.statusTarget.textContent = mode === "add" ? "Click the wall to place at least three vertices." : "Select a hold to edit its vertices."
    this.saveTarget.disabled = true
    this.dispatch("started")
  }

  selectHold(event) {
    if (!this.active || this.mode !== "edit" || event.target.closest(".vertex-handle")) return
    event.preventDefault()
    const group = event.currentTarget
    if (this.group === group) return
    if (this.dirty) {
      this.statusTarget.textContent = "Save or cancel changes to the current hold first."
      return
    }
    this.group?.classList.remove("is-polygon-selected")
    this.group = group
    this.group.classList.add("is-polygon-selected")
    this.holdId = group.dataset.holdKey
    this.points = this.readPoints(group)
    this.originalPoints = this.points.map((point) => [...point])
    this.dirty = false
    this.saveTarget.disabled = true
    this.statusTarget.textContent = `Hold ${this.holdId}: drag a green vertex. Arrow keys also move a focused vertex.`
    this.renderHandles()
  }

  readPoints(group) {
    return group.querySelector("polygon").getAttribute("points").trim().split(/\s+/).map((point) => point.split(",").map(Number))
  }

  renderHandles() {
    this.svgTarget.querySelectorAll(".vertex-handle, .vertex-dot").forEach((node) => node.remove())
    if (!this.group) return
    this.handles = []
    this.dots = []
    this.points.forEach(([x, y], index) => {
      const handle = document.createElementNS(SVG_NS, "circle")
      handle.setAttribute("class", "vertex-handle")
      handle.setAttribute("cx", x)
      handle.setAttribute("cy", y)
      handle.setAttribute("r", "12")
      handle.setAttribute("tabindex", "0")
      handle.setAttribute("role", "button")
      handle.setAttribute("aria-label", `Vertex ${index + 1} of hold ${this.holdId}. Use arrow keys to move.`)
      handle.dataset.index = index
      handle.addEventListener("pointerdown", (event) => this.pointerDown(event))
      handle.addEventListener("keydown", (event) => this.keydownHandle(event))
      const dot = document.createElementNS(SVG_NS, "circle")
      dot.setAttribute("class", "vertex-dot")
      dot.setAttribute("cx", x)
      dot.setAttribute("cy", y)
      dot.setAttribute("r", "5")
      this.svgTarget.append(handle, dot)
      this.handles.push(handle)
      this.dots.push(dot)
    })
    this.resizeHandles()
  }

  addPoint(event) {
    if (!this.active || this.mode !== "add" || this.saving || this.drag) return
    if (event.target.closest(".vertex-handle, .vertex-dot")) return
    const [x, y] = this.imagePoint(event)
    this.points.push([Math.round(Math.max(0, Math.min(this.widthValue, x))), Math.round(Math.max(0, Math.min(this.heightValue, y)))])
    this.renderDraft()
  }

  undoPoint() {
    if (!this.active || this.saving || this.mode !== "add") return
    this.points.pop()
    this.renderDraft()
  }

  renderDraft() {
    this.svgTarget.querySelectorAll(".new-polygon-draft, .new-polygon-dot").forEach((node) => node.remove())
    if (this.points.length) {
      const polygon = document.createElementNS(SVG_NS, "polygon")
      polygon.setAttribute("class", "new-polygon-draft")
      polygon.setAttribute("points", this.points.map((point) => point.join(",")).join(" "))
      this.svgTarget.append(polygon)
      this.points.forEach(([x, y]) => {
        const dot = document.createElementNS(SVG_NS, "circle")
        dot.setAttribute("class", "new-polygon-dot")
        dot.setAttribute("cx", x)
        dot.setAttribute("cy", y)
        dot.setAttribute("r", 7)
        this.svgTarget.append(dot)
      })
    }
    this.saveTarget.disabled = this.points.length < 3
    this.statusTarget.textContent = `${this.points.length} vertices. ${this.points.length < 3 ? "Add at least three." : "Save this polygon or add more points."}`
  }

  resizeHandles() {
    if (!this.handles?.length) return
    const matrix = this.svgTarget.getScreenCTM()
    if (!matrix) return
    const scale = Math.hypot(matrix.a, matrix.b)
    if (!scale) return
    this.handles.forEach((handle) => handle.setAttribute("r", 12 / scale))
    this.dots.forEach((dot) => dot.setAttribute("r", 5 / scale))
  }

  pointerDown(event) {
    if (event.button !== 0 || !this.active || this.saving || this.drag) return
    event.preventDefault()
    event.stopPropagation()
    const index = Number(event.currentTarget.dataset.index)
    const [x, y] = this.imagePoint(event)
    const [vertexX, vertexY] = this.points[index]
    this.drag = { pointerId: event.pointerId, index, offset: [vertexX - x, vertexY - y] }
    event.currentTarget.setPointerCapture(event.pointerId)
  }

  pointerMove(event) {
    if (!this.drag || event.pointerId !== this.drag.pointerId) return
    event.preventDefault()
    const [x, y] = this.imagePoint(event)
    const [offsetX, offsetY] = this.drag.offset
    this.moveVertex(this.drag.index, [x + offsetX, y + offsetY])
  }

  pointerEnd(event) {
    if (!this.drag || event.pointerId !== this.drag.pointerId) return
    this.drag = null
  }

  keydownHandle(event) {
    const moves = { ArrowLeft: [-1, 0], ArrowRight: [1, 0], ArrowUp: [0, -1], ArrowDown: [0, 1] }
    const move = moves[event.key]
    if (!move || this.saving) return
    event.preventDefault()
    event.stopPropagation()
    const index = Number(event.currentTarget.dataset.index)
    const step = event.shiftKey ? 10 : 1
    this.moveVertex(index, [this.points[index][0] + move[0] * step, this.points[index][1] + move[1] * step])
  }

  imagePoint(event) {
    const matrix = this.svgTarget.getScreenCTM().inverse()
    const point = new DOMPoint(event.clientX, event.clientY).matrixTransform(matrix)
    return [point.x, point.y]
  }

  moveVertex(index, [x, y]) {
    const clamp = (value, limit) => Math.round(Math.max(0, Math.min(limit, value)) * 100) / 100
    this.points[index] = [clamp(x, this.widthValue), clamp(y, this.heightValue)]
    this.updatePolygon()
    for (const node of [this.handles[index], this.dots[index]]) {
      node.setAttribute("cx", this.points[index][0])
      node.setAttribute("cy", this.points[index][1])
    }
    this.dirty = JSON.stringify(this.points) !== JSON.stringify(this.originalPoints)
    this.saveTarget.disabled = !this.dirty
    this.statusTarget.textContent = this.dirty ? `Unsaved changes to hold ${this.holdId}.` : `Hold ${this.holdId}: no changes.`
  }

  updatePolygon() {
    this.group.querySelector("polygon").setAttribute("points", this.points.map((point) => point.join(",")).join(" "))
    const label = this.group.querySelector(".hold-label")
    label.setAttribute("x", this.points.reduce((sum, point) => sum + point[0], 0) / this.points.length)
    label.setAttribute("y", this.points.reduce((sum, point) => sum + point[1], 0) / this.points.length)
  }

  async save() {
    if (!this.active || this.saving || this.drag || (this.mode === "edit" ? !this.dirty : this.points.length < 3)) return
    this.saving = true
    this.saveTarget.disabled = true
    this.statusTarget.textContent = this.mode === "edit" ? `Saving hold ${this.holdId}…` : "Saving polygon…"
    try {
      const response = await fetch(this.mode === "edit" ? this.urlTemplateValue.replace("__hold__", this.holdId) : this.createUrlValue, {
        method: this.mode === "edit" ? "PATCH" : "POST",
        headers: { "Content-Type": "application/json", Accept: "application/json", "X-CSRF-Token": document.querySelector("meta[name='csrf-token']")?.content || "" },
        body: JSON.stringify({ polygon: this.points })
      })
      if (!response.ok) {
        const result = await response.json().catch(() => null)
        throw new Error(result?.errors?.join(" ") || "Could not save the polygon.")
      }
      const saved = await response.json()
      if (this.mode === "add") this.appendHold(saved)
      this.group?.classList.remove("is-polygon-selected")
      this.svgTarget.querySelectorAll(".vertex-handle, .vertex-dot").forEach((node) => node.remove())
      this.group = null
      this.holdId = null
      this.points = []
      this.dirty = false
      if (this.mode === "add") this.renderDraft()
      this.statusTarget.textContent = `Saved ${saved.id}. ${this.mode === "add" ? "Add another polygon" : "Select another hold"} or click Done.`
    } catch (error) {
      this.statusTarget.textContent = error.message
      this.saveTarget.disabled = false
    } finally {
      this.saving = false
    }
  }

  cancel() {
    if (!this.active || this.saving) return
    if (this.group && this.dirty) {
      this.points = this.originalPoints.map((point) => [...point])
      this.updatePolygon()
    }
    this.group?.classList.remove("is-polygon-selected")
    this.svgTarget.querySelectorAll(".vertex-handle, .vertex-dot").forEach((node) => node.remove())
    this.group = null
    this.holdId = null
    this.points = []
    this.dirty = false
    if (this.mode === "add") this.renderDraft()
    this.saveTarget.disabled = true
    this.statusTarget.textContent = this.mode === "add" ? "Click the wall to place vertices." : "Select a hold to edit its vertices."
  }

  appendHold({ id, polygon }) {
    const group = document.createElementNS(SVG_NS, "g")
    group.setAttribute("class", "hold-group")
    group.setAttribute("role", "button")
    group.setAttribute("tabindex", "0")
    group.setAttribute("aria-label", `Hold ${id}`)
    group.setAttribute("aria-pressed", "false")
    group.setAttribute("data-wall-map-target", "hold")
    group.setAttribute("data-hold-key", id)
    group.setAttribute("data-action", "click->wall-map#select keydown.enter->wall-map#select keydown.space->wall-map#select click->wall-polygons#selectHold keydown.enter->wall-polygons#selectHold keydown.space->wall-polygons#selectHold")
    const shape = document.createElementNS(SVG_NS, "polygon")
    shape.setAttribute("class", "hold-polygon")
    shape.setAttribute("vector-effect", "non-scaling-stroke")
    shape.setAttribute("points", polygon.map((point) => point.join(",")).join(" "))
    const label = document.createElementNS(SVG_NS, "text")
    label.setAttribute("class", "hold-label")
    label.setAttribute("text-anchor", "middle")
    label.setAttribute("dominant-baseline", "central")
    label.setAttribute("x", polygon.reduce((sum, point) => sum + point[0], 0) / polygon.length)
    label.setAttribute("y", polygon.reduce((sum, point) => sum + point[1], 0) / polygon.length)
    label.textContent = id.slice(1)
    group.append(shape, label)
    this.svgTarget.append(group)
  }

  done() {
    if (!this.active || this.saving) return
    this.cancel()
    this.finish()
  }

  finish() {
    this.active = false
    this.mode = null
    this.drag = null
    this.element.classList.remove("is-polygon-editing")
    this.group?.classList.remove("is-polygon-selected")
    this.svgTarget.querySelectorAll(".vertex-handle, .vertex-dot").forEach((node) => node.remove())
    this.group = null
    this.holdId = null
    this.dirty = false
    this.toolbarTarget.hidden = true
  }
}
