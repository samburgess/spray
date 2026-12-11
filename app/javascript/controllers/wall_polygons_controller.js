import { Controller } from "@hotwired/stimulus"

const SVG_NS = "http://www.w3.org/2000/svg"
const EDITOR_PROMPT = "Select a hold to edit or choose Add polygon."

export default class extends Controller {
  static targets = ["svg", "toolbar", "status", "addPolygon", "undoPoint", "save", "deletePolygon", "vertexMenu", "addVertexButton", "deleteVertexButton"]
  static values = { urlTemplate: String, createUrl: String, width: Number, height: Number }

  connect() {
    this.active = false
    this.drag = null
    this.longPress = null
    this.onPointerMove = (event) => this.pointerMove(event)
    this.onPointerEnd = (event) => this.pointerEnd(event)
    this.onOutsidePointerDown = (event) => { if (!this.vertexMenuTarget.contains(event.target)) this.hideVertexMenu() }
    this.onSuppressedClick = (event) => {
      if (!this.suppressClickUntil || Date.now() > this.suppressClickUntil) return
      event.preventDefault()
      event.stopImmediatePropagation()
      this.suppressClickUntil = null
    }
    this.onKeydown = (event) => { if (event.key === "Escape" && this.active) this.cancel() }
    window.addEventListener("pointermove", this.onPointerMove)
    window.addEventListener("pointerup", this.onPointerEnd)
    window.addEventListener("pointercancel", this.onPointerEnd)
    document.addEventListener("keydown", this.onKeydown)
    document.addEventListener("pointerdown", this.onOutsidePointerDown)
    this.svgTarget.addEventListener("click", this.onSuppressedClick, true)
  }

  disconnect() {
    window.removeEventListener("pointermove", this.onPointerMove)
    window.removeEventListener("pointerup", this.onPointerEnd)
    window.removeEventListener("pointercancel", this.onPointerEnd)
    document.removeEventListener("keydown", this.onKeydown)
    document.removeEventListener("pointerdown", this.onOutsidePointerDown)
    this.svgTarget.removeEventListener("click", this.onSuppressedClick, true)
    this.clearLongPress()
  }

  start() {
    if (this.active) return
    this.active = true
    this.element.classList.add("is-polygon-editing")
    this.toolbarTarget.hidden = false
    this.clearSelection()
    this.statusTarget.textContent = EDITOR_PROMPT
    this.dispatch("started")
    this.addPolygonTarget.focus()
  }

  add() {
    if (!this.active || this.drawing || this.dirty || this.saving || this.drag) return
    this.clearSelection()
    this.drawing = true
    this.updateToolbar()
    this.statusTarget.textContent = "Click or tap the wall to place at least three vertices."
  }

  updateToolbar() {
    this.addPolygonTarget.disabled = this.saving || this.drawing || this.dirty
    this.undoPointTarget.hidden = !this.drawing
    this.undoPointTarget.disabled = this.saving || this.points.length === 0
    this.saveTarget.disabled = this.saving || (this.drawing ? this.points.length < 3 : !this.dirty)
    this.deletePolygonTarget.hidden = !this.group
    this.deletePolygonTarget.disabled = this.saving || !this.group
  }

  selectHold(event) {
    if (!this.active || event.target.closest(".vertex-handle")) return
    event.preventDefault()
    if (this.drawing || this.saving || this.drag) return
    const group = event.currentTarget
    if (this.group === group) return
    if (this.dirty) {
      this.statusTarget.textContent = "Save or discard changes to the current hold first."
      return
    }
    this.group?.classList.remove("is-polygon-selected")
    this.hideVertexMenu()
    this.group = group
    this.group.classList.add("is-polygon-selected")
    this.holdId = group.dataset.holdKey
    this.points = this.readPoints(group)
    this.originalPoints = this.points.map((point) => [...point])
    this.dirty = false
    this.updateToolbar()
    this.statusTarget.textContent = `Hold ${this.holdId}: drag vertices; double-click or long-press to add or delete one.`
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
    if (!this.active || !this.drawing || this.saving || this.drag) return
    if (event.target.closest(".vertex-handle, .vertex-dot")) return
    const [x, y] = this.imagePoint(event)
    this.points.push([Math.round(Math.max(0, Math.min(this.widthValue, x))), Math.round(Math.max(0, Math.min(this.heightValue, y)))])
    this.renderDraft()
  }

  undoPoint() {
    if (!this.active || this.saving || !this.drawing) return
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
    this.updateToolbar()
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
    this.hideVertexMenu()
    this.beginLongPress(event)
    const index = Number(event.currentTarget.dataset.index)
    const [x, y] = this.imagePoint(event)
    const [vertexX, vertexY] = this.points[index]
    this.drag = { pointerId: event.pointerId, index, offset: [vertexX - x, vertexY - y] }
    event.currentTarget.setPointerCapture(event.pointerId)
  }

  pointerMove(event) {
    if (this.longPress?.pointerId === event.pointerId) {
      if (Math.hypot(event.clientX - this.longPress.x, event.clientY - this.longPress.y) <= 8) return
      this.clearLongPress()
    }
    if (!this.drag || event.pointerId !== this.drag.pointerId) return
    event.preventDefault()
    const [x, y] = this.imagePoint(event)
    const [offsetX, offsetY] = this.drag.offset
    this.moveVertex(this.drag.index, [x + offsetX, y + offsetY])
  }

  pointerEnd(event) {
    if (this.longPress?.pointerId === event.pointerId) this.clearLongPress()
    if (!this.drag || event.pointerId !== this.drag.pointerId) return
    this.drag = null
  }

  pressOnSvg(event) {
    if (!this.active || !this.group || this.saving || event.pointerType !== "touch" || event.target.closest(".vertex-handle")) return
    if (!event.isPrimary) { this.clearLongPress(); return }
    this.hideVertexMenu()
    this.beginLongPress(event)
  }

  beginLongPress(event) {
    if (event.pointerType !== "touch" || event.isPrimary === false) return
    this.clearLongPress()
    const target = event.target
    const x = event.clientX
    const y = event.clientY
    this.longPress = { pointerId: event.pointerId, x, y, timer: setTimeout(() => {
      this.longPress = null
      this.drag = null
      this.showVertexAction(target, x, y)
      this.suppressClickUntil = Date.now() + 700
    }, 500) }
  }

  clearLongPress() {
    if (this.longPress) clearTimeout(this.longPress.timer)
    this.longPress = null
  }

  doubleClick(event) {
    if (!this.active || !this.group || this.saving || event.target.closest(".vertex-menu")) return
    event.preventDefault()
    this.showVertexAction(event.target, event.clientX, event.clientY)
  }

  preventContextMenu(event) {
    if (this.active) event.preventDefault()
  }

  showVertexAction(target, clientX, clientY) {
    if (!this.active || !this.group || this.saving) return
    const handle = target.closest(".vertex-handle")
    const index = handle ? Number(handle.dataset.index) : null
    if (index !== null && this.points.length <= 3) {
      this.statusTarget.textContent = "A polygon needs at least three vertices."
      return
    }
    this.vertexAction = { index, point: index === null ? this.imagePoint({ clientX, clientY }) : null }
    this.addVertexButtonTarget.hidden = index !== null
    this.deleteVertexButtonTarget.hidden = index === null
    this.vertexMenuTarget.hidden = false
    const rect = this.vertexMenuTarget.getBoundingClientRect()
    this.vertexMenuTarget.style.left = `${Math.max(8, Math.min(clientX, window.innerWidth - rect.width - 8))}px`
    this.vertexMenuTarget.style.top = `${Math.max(8, Math.min(clientY, window.innerHeight - rect.height - 8))}px`
    this.vertexMenuTarget.querySelector("button:not([hidden])").focus()
  }

  hideVertexMenu() {
    if (this.vertexMenuTarget) this.vertexMenuTarget.hidden = true
    this.vertexAction = null
  }

  addVertex() {
    if (!this.vertexAction || this.vertexAction.index !== null) return
    const [x, y] = this.vertexAction.point
    const point = [Math.round(Math.max(0, Math.min(this.widthValue, x)) * 100) / 100, Math.round(Math.max(0, Math.min(this.heightValue, y)) * 100) / 100]
    let nearest = 0
    let distance = Infinity
    this.points.forEach(([ax, ay], index) => {
      const [bx, by] = this.points[(index + 1) % this.points.length]
      const lengthSquared = (bx - ax) ** 2 + (by - ay) ** 2
      const t = lengthSquared ? Math.max(0, Math.min(1, ((point[0] - ax) * (bx - ax) + (point[1] - ay) * (by - ay)) / lengthSquared)) : 0
      const squared = (point[0] - ax - t * (bx - ax)) ** 2 + (point[1] - ay - t * (by - ay)) ** 2
      if (squared < distance) { distance = squared; nearest = index }
    })
    this.points.splice(nearest + 1, 0, point)
    this.vertexChanged()
  }

  deleteVertex() {
    if (!this.vertexAction || this.vertexAction.index === null || this.points.length <= 3) return
    this.points.splice(this.vertexAction.index, 1)
    this.vertexChanged()
  }

  vertexChanged() {
    this.hideVertexMenu()
    this.updatePolygon()
    this.renderHandles()
    this.updateEditedStatus()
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
    this.updateEditedStatus()
  }

  updateEditedStatus() {
    this.dirty = JSON.stringify(this.points) !== JSON.stringify(this.originalPoints)
    this.updateToolbar()
    this.statusTarget.textContent = this.dirty ? `Unsaved changes to hold ${this.holdId}.` : `Hold ${this.holdId}: no changes.`
  }

  updatePolygon() {
    this.group.querySelector("polygon").setAttribute("points", this.points.map((point) => point.join(",")).join(" "))
    const label = this.group.querySelector(".hold-label")
    label.setAttribute("x", this.points.reduce((sum, point) => sum + point[0], 0) / this.points.length)
    label.setAttribute("y", this.points.reduce((sum, point) => sum + point[1], 0) / this.points.length)
  }

  async save() {
    if (!this.active || this.saving || this.drag || (this.drawing ? this.points.length < 3 : !this.dirty)) return
    this.hideVertexMenu()
    this.saving = true
    this.updateToolbar()
    this.statusTarget.textContent = this.drawing ? "Saving polygon…" : `Saving hold ${this.holdId}…`
    try {
      const response = await fetch(this.drawing ? this.createUrlValue : this.urlTemplateValue.replace("__hold__", this.holdId), {
        method: this.drawing ? "POST" : "PATCH",
        headers: { "Content-Type": "application/json", Accept: "application/json", "X-CSRF-Token": document.querySelector("meta[name='csrf-token']")?.content || "" },
        body: JSON.stringify({ polygon: this.points })
      })
      if (!response.ok) {
        const result = await response.json().catch(() => null)
        throw new Error(result?.errors?.join(" ") || "Could not save the polygon.")
      }
      const saved = await response.json()
      if (this.drawing) this.appendHold(saved)
      this.clearSelection()
      this.statusTarget.textContent = `Saved ${saved.id}. ${EDITOR_PROMPT}`
    } catch (error) {
      this.statusTarget.textContent = error.message
    } finally {
      this.saving = false
      this.updateToolbar()
    }
  }

  async deletePolygon() {
    if (!this.active || !this.group || this.saving || this.drag) return
    if (!window.confirm(`Delete hold ${this.holdId} and its polygon?`)) return

    this.hideVertexMenu()
    this.saving = true
    this.updateToolbar()
    this.statusTarget.textContent = `Deleting hold ${this.holdId}…`
    try {
      const response = await fetch(this.urlTemplateValue.replace("__hold__", this.holdId), {
        method: "DELETE",
        headers: { Accept: "application/json", "X-CSRF-Token": document.querySelector("meta[name='csrf-token']")?.content || "" }
      })
      if (!response.ok) throw new Error("Could not delete the polygon.")
      const deletedId = this.holdId
      this.group.remove()
      this.clearSelection()
      this.statusTarget.textContent = `Deleted ${deletedId}. ${EDITOR_PROMPT}`
    } catch (error) {
      this.statusTarget.textContent = error.message
    } finally {
      this.saving = false
      this.updateToolbar()
    }
  }

  cancel() {
    if (!this.active || this.saving) return
    if (this.group && this.dirty) {
      this.points = this.originalPoints
      this.updatePolygon()
    }
    this.clearSelection()
    this.statusTarget.textContent = EDITOR_PROMPT
  }

  clearSelection() {
    this.clearLongPress()
    this.hideVertexMenu()
    this.drag = null
    this.suppressClickUntil = null
    this.group?.classList.remove("is-polygon-selected")
    this.svgTarget.querySelectorAll(".vertex-handle, .vertex-dot, .new-polygon-draft, .new-polygon-dot").forEach((node) => node.remove())
    this.group = null
    this.holdId = null
    this.handles = []
    this.dots = []
    this.points = []
    this.originalPoints = null
    this.dirty = false
    this.drawing = false
    this.updateToolbar()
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
    this.active = false
    this.element.classList.remove("is-polygon-editing")
    this.toolbarTarget.hidden = true
  }
}
