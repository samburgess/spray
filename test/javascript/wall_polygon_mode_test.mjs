import { readFile } from "node:fs/promises"
import assert from "node:assert/strict"
import test from "node:test"

const source = (await readFile(new URL("../../app/javascript/controllers/wall_polygons_controller.js", import.meta.url), "utf8"))
  .replace('import { Controller } from "@hotwired/stimulus"', 'class Controller {}')
const { default: WallPolygons } = await import(`data:text/javascript;base64,${Buffer.from(source).toString("base64")}`)

test("edit mode stays active after save and ends on Done", async () => {
  const controller = new WallPolygons()
  const classes = new Set()
  controller.element = { classList: { add: (name) => classes.add(name), remove: (name) => classes.delete(name) } }
  controller.toolbarTarget = { hidden: true }
  controller.statusTarget = { textContent: "" }
  controller.saveTarget = { disabled: false }
  controller.svgTarget = { querySelectorAll: () => [] }
  controller.dispatch = () => {}
  controller.urlTemplateValue = "/walls/vw-spray/holds/__hold__"
  controller.start()
  controller.holdId = "H0001"
  controller.points = [[1, 1], [2, 1], [2, 2]]
  controller.dirty = true
  controller.group = { classList: { remove() {} } }
  const previousDocument = globalThis.document
  const previousFetch = globalThis.fetch
  globalThis.document = { querySelector: () => ({ content: "csrf" }) }
  globalThis.fetch = async () => ({ ok: true, json: async () => ({ id: "H0001" }) })
  try {
    await controller.save()
    assert.equal(controller.active, true)
    assert.equal(controller.mode, "edit")
    assert.equal(controller.toolbarTarget.hidden, false)
    controller.done()
    assert.equal(controller.active, false)
    assert.equal(controller.toolbarTarget.hidden, true)
    assert.equal(classes.has("is-polygon-editing"), false)
  } finally {
    globalThis.document = previousDocument
    globalThis.fetch = previousFetch
  }
})

test("add mode accepts another polygon after save", async () => {
  const controller = new WallPolygons()
  controller.element = { classList: { add() {}, remove() {} } }
  controller.toolbarTarget = { hidden: true }
  controller.statusTarget = { textContent: "" }
  controller.saveTarget = { disabled: false }
  controller.svgTarget = { querySelectorAll: () => [] }
  controller.dispatch = () => {}
  controller.createUrlValue = "/walls/vw-spray/holds"
  controller.renderDraft = () => { controller.saveTarget.disabled = controller.points.length < 3 }
  let added
  controller.appendHold = (hold) => { added = hold }
  controller.add()
  controller.points = [[1, 1], [2, 1], [2, 2]]
  controller.renderDraft()
  const previousDocument = globalThis.document
  const previousFetch = globalThis.fetch
  let request
  globalThis.document = { querySelector: () => ({ content: "csrf" }) }
  globalThis.fetch = async (url, options) => {
    request = { url, ...options }
    return { ok: true, json: async () => ({ id: "H0523", polygon: [[1, 1], [2, 1], [2, 2]] }) }
  }
  try {
    await controller.save()
    assert.equal(request.method, "POST")
    assert.equal(added.id, "H0523")
    assert.equal(controller.active, true)
    assert.equal(controller.mode, "add")
    assert.deepEqual(controller.points, [])
    assert.equal(controller.toolbarTarget.hidden, false)
  } finally {
    globalThis.document = previousDocument
    globalThis.fetch = previousFetch
  }
})
