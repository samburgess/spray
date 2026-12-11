import { readFile } from "node:fs/promises"
import assert from "node:assert/strict"
import test from "node:test"

const source = (await readFile(new URL("../../app/javascript/controllers/wall_polygons_controller.js", import.meta.url), "utf8"))
  .replace('import { Controller } from "@hotwired/stimulus"', 'class Controller {}')
const { default: WallPolygons } = await import(`data:text/javascript;base64,${Buffer.from(source).toString("base64")}`)

function editor(points) {
  const controller = new WallPolygons()
  controller.active = true
  controller.group = {}
  controller.holdId = "H0001"
  controller.widthValue = 100
  controller.heightValue = 100
  controller.points = points.map((point) => [...point])
  controller.originalPoints = points.map((point) => [...point])
  controller.vertexMenuTarget = { hidden: true, style: {} }
  controller.addPolygonTarget = {}
  controller.undoPointTarget = {}
  controller.deletePolygonTarget = {}
  controller.saveTarget = { disabled: true }
  controller.statusTarget = {}
  controller.updatePolygon = () => {}
  controller.renderHandles = () => {}
  return controller
}

test("double click offers deletion on a vertex and addition elsewhere", () => {
  const controller = editor([[0, 0], [80, 0], [80, 80], [0, 80]])
  controller.addVertexButtonTarget = { hidden: true }
  controller.deleteVertexButtonTarget = { hidden: true }
  controller.vertexMenuTarget.getBoundingClientRect = () => ({ width: 100, height: 40 })
  controller.vertexMenuTarget.querySelector = () => ({ focus() {} })
  controller.imagePoint = () => [40, 5]
  const previousWindow = globalThis.window
  globalThis.window = { innerWidth: 500, innerHeight: 500 }
  try {
    let prevented = false
    controller.doubleClick({ target: { closest: (selector) => selector === ".vertex-handle" ? { dataset: { index: "1" } } : null }, clientX: 20, clientY: 20, preventDefault() { prevented = true } })
    assert.equal(prevented, true)
    assert.equal(controller.deleteVertexButtonTarget.hidden, false)
    controller.deleteVertex()
    assert.deepEqual(controller.points, [[0, 0], [80, 80], [0, 80]])
    assert.equal(controller.saveTarget.disabled, false)

    controller.doubleClick({ target: { closest: () => null }, clientX: 30, clientY: 30, preventDefault() {} })
    assert.equal(controller.addVertexButtonTarget.hidden, false)
    controller.addVertex()
    assert.deepEqual(controller.points, [[0, 0], [40, 5], [80, 80], [0, 80]])
  } finally {
    globalThis.window = previousWindow
  }
})

test("three-vertex polygons cannot offer deletion", () => {
  const controller = editor([[0, 0], [80, 0], [0, 80]])
  controller.showVertexAction({ closest: () => ({ dataset: { index: "0" } }) }, 10, 10)
  assert.equal(controller.vertexMenuTarget.hidden, true)
  assert.match(controller.statusTarget.textContent, /at least three/)
})

test("moving a touch cancels its long press", () => {
  const controller = editor([[0, 0], [80, 0], [0, 80]])
  let fired = false
  controller.showVertexAction = () => { fired = true }
  controller.beginLongPress({ pointerType: "touch", pointerId: 1, clientX: 10, clientY: 10, target: {} })
  controller.pointerMove({ pointerId: 1, clientX: 20, clientY: 10 })
  assert.equal(controller.longPress, null)
  assert.equal(fired, false)
})

test("deleting a selected polygon removes it after a successful request", async () => {
  const controller = editor([[0, 0], [80, 0], [0, 80]])
  controller.urlTemplateValue = "/walls/vw-spray/holds/__hold__"
  controller.deletePolygonTarget = { disabled: false }
  let removed = false
  controller.group = { classList: { remove() {} }, remove() { removed = true } }
  controller.svgTarget = { querySelectorAll: () => [] }
  const previousWindow = globalThis.window
  const previousDocument = globalThis.document
  const previousFetch = globalThis.fetch
  let request
  globalThis.window = { confirm: () => true }
  globalThis.document = { querySelector: () => ({ content: "csrf" }) }
  globalThis.fetch = async (url, options) => { request = { url, ...options }; return { ok: true } }
  try {
    await controller.deletePolygon()
    assert.equal(request.url, "/walls/vw-spray/holds/H0001")
    assert.equal(request.method, "DELETE")
    assert.equal(removed, true)
    assert.equal(controller.group, null)
    assert.equal(controller.deletePolygonTarget.disabled, true)
  } finally {
    globalThis.window = previousWindow
    globalThis.document = previousDocument
    globalThis.fetch = previousFetch
  }
})
