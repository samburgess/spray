import { readFile } from "node:fs/promises"
import assert from "node:assert/strict"
import test from "node:test"

const source = (await readFile(new URL("../../app/javascript/controllers/wall_zoom_controller.js", import.meta.url), "utf8"))
  .replace('import { Controller } from "@hotwired/stimulus"', 'class Controller {}')
const { default: WallZoom } = await import(`data:text/javascript;base64,${Buffer.from(source).toString("base64")}`)
globalThis.ResizeObserver = class { observe() {} disconnect() {} }
globalThis.window = { matchMedia: () => ({ matches: false }) }

function setup() {
  const controller = new WallZoom()
  const captures = new Set()
  controller.stageTarget = {
    clientWidth: 800, clientHeight: 600, clientLeft: 0, clientTop: 0,
    style: {},
    classList: { toggle() {}, add() {}, remove() {} },
    addEventListener() {}, removeEventListener() {},
    getBoundingClientRect: () => ({ left: 0, top: 0 }),
    setPointerCapture: (id) => captures.add(id),
    hasPointerCapture: (id) => captures.has(id),
    releasePointerCapture: (id) => captures.delete(id)
  }
  controller.contentTarget = { style: {}, offsetWidth: 800, offsetHeight: 600 }
  controller.zoomInTarget = {}
  controller.zoomOutTarget = {}
  controller.levelTarget = {}
  controller.dispatch = () => {}
  controller.connect()
  return controller
}
const pointer = (id, x, y) => ({ pointerId: id, button: 0, clientX: x, clientY: y, target: { closest: () => null } })

test("zoom stays anchored at the cursor, respects limits, and resets to fit", () => {
  const c = setup()
  c.zoomAt(2, { x: 200, y: 150 })
  assert.deepEqual([c.scale, c.x, c.y], [2, -200, -150])
  c.zoomAt(100)
  assert.equal(c.scale, 6)
  assert.equal(c.zoomInTarget.disabled, true)
  c.reset()
  assert.equal(c.scale, 1)
  assert.equal(c.x, 0)
  assert.equal(c.y, 0)
  assert.equal(c.zoomOutTarget.disabled, true)
})

test("dragging pans without selecting a hold; a subsequent tap can select", () => {
  const c = setup()
  c.zoomAt(2)
  c.pointerDown(pointer(1, 300, 300))
  c.pointerMove(pointer(1, 400, 350))
  c.pointerEnd(pointer(1, 400, 350))
  assert.deepEqual([c.x, c.y], [-300, -250])
  let blocked = false
  c.onClick({ detail: 1, target: { closest: () => null }, preventDefault() {}, stopImmediatePropagation() { blocked = true } })
  assert.equal(blocked, true)
  c.pointerDown(pointer(1, 400, 350))
  c.pointerMove(pointer(1, 402, 351))
  c.pointerEnd(pointer(1, 402, 351))
  assert.equal(c.suppressClick, false)
})

test("pinch zooms around its midpoint and continues with one-finger panning", () => {
  const c = setup()
  c.pointerDown(pointer(1, 300, 300))
  c.pointerDown(pointer(2, 500, 300))
  c.pointerMove(pointer(2, 700, 300))
  assert.deepEqual([c.scale, c.x, c.y], [2, -300, -300])
  c.pointerEnd(pointer(2, 700, 300))
  c.pointerMove(pointer(1, 350, 300))
  assert.deepEqual([c.scale, c.x, c.y], [2, -250, -300])
  assert.equal(c.suppressClick, true)
})

test("pan and resize keep the image within the viewport", () => {
  const c = setup()
  c.zoomAt(2)
  c.x = -900
  c.y = 500
  c.render()
  assert.deepEqual([c.x, c.y], [-800, 0])
  c.stageTarget.clientWidth = 400
  c.contentTarget.offsetWidth = 400
  c.render()
  assert.equal(c.x, -400)
})

test("mobile zoom grows the viewport downward and keeps the photo covering it", () => {
  window.matchMedia = () => ({ matches: true })
  const c = setup()
  c.stageTarget.clientWidth = 390
  c.stageTarget.maxHeight = Infinity
  Object.defineProperty(c.stageTarget, "clientHeight", {
    get() { return this.style.height ? Math.min(parseFloat(this.style.height), this.maxHeight) : 293 }
  })
  c.contentTarget.offsetWidth = 390
  c.contentTarget.offsetHeight = 293
  c.zoomAt(2)
  assert.equal(c.stageTarget.style.height, "586px")
  assert.equal(c.y, 0)

  // CSS caps the portrait viewport at the available screen height.
  c.stageTarget.maxHeight = 500
  c.zoomAt(3)
  assert.equal(c.stageTarget.style.height, "879px")
  assert.ok(c.y <= 0 && c.y >= 500 - 879)
  c.reset()
  assert.equal(c.stageTarget.style.height, "")
  window.matchMedia = () => ({ matches: false })
})

test("cancelled gestures clear pointers and do not turn into selections", () => {
  const c = setup()
  c.pointerDown(pointer(1, 200, 200))
  c.pointerEnd({ ...pointer(1, 200, 200), type: "pointercancel" })
  assert.equal(c.pointers.size, 0)
  assert.equal(c.gesture, null)
  assert.equal(c.suppressClick, true)
})
