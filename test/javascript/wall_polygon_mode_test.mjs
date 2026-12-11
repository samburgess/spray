import { readFile } from "node:fs/promises"
import assert from "node:assert/strict"
import test from "node:test"

const source = (await readFile(new URL("../../app/javascript/controllers/wall_polygons_controller.js", import.meta.url), "utf8"))
  .replace('import { Controller } from "@hotwired/stimulus"', 'class Controller {}')
const { default: WallPolygons } = await import(`data:text/javascript;base64,${Buffer.from(source).toString("base64")}`)

test("one editor session can create and then edit a polygon", async () => {
  const controller = new WallPolygons()
  const classes = new Set()
  controller.element = { classList: { add: (name) => classes.add(name), remove: (name) => classes.delete(name) } }
  controller.toolbarTarget = { hidden: true }
  controller.statusTarget = {}
  controller.addPolygonTarget = { focus() {} }
  controller.undoPointTarget = {}
  controller.saveTarget = {}
  controller.deletePolygonTarget = {}
  controller.svgTarget = { querySelectorAll: () => [] }
  controller.dispatch = () => {}
  controller.createUrlValue = "/walls/vw-spray/holds"
  controller.urlTemplateValue = "/walls/vw-spray/holds/__hold__"
  controller.widthValue = controller.heightValue = 100
  controller.imagePoint = (event) => event.point
  controller.renderDraft = () => controller.updateToolbar()
  controller.renderHandles = () => {}
  controller.updatePolygon = () => {}
  const vertices = [[1, 1], [2, 1], [2, 2]]
  const group = { dataset: { holdKey: "H0523" }, classList: { add() {}, remove() {} } }
  const holdEvent = { currentTarget: group, target: { closest: () => null }, preventDefault() {} }
  let added
  controller.appendHold = (hold) => { added = hold }
  controller.readPoints = () => added.polygon

  const previousDocument = globalThis.document
  const previousFetch = globalThis.fetch
  const requests = []
  globalThis.document = { querySelector: () => ({ content: "csrf" }) }
  globalThis.fetch = async (url, { method, body }) => {
    requests.push({ url, method, ...JSON.parse(body) })
    return { ok: true, json: async () => ({ id: "H0523", polygon: JSON.parse(body).polygon }) }
  }
  try {
    controller.start()
    assert.equal(controller.undoPointTarget.hidden, true)
    controller.add()
    controller.selectHold(holdEvent)
    assert.equal(controller.group, null)
    assert.equal(controller.undoPointTarget.hidden, false)
    for (const point of vertices) controller.addPoint({ ...holdEvent, point })
    controller.undoPoint()
    assert.equal(controller.saveTarget.disabled, true)
    controller.addPoint({ ...holdEvent, point: vertices[2] })
    await controller.save()
    assert.deepEqual(added.polygon, vertices)
    assert.deepEqual(controller.points, [])
    assert.equal(controller.active, true)
    assert.equal(controller.addPolygonTarget.disabled, false)

    controller.selectHold(holdEvent)
    assert.equal(controller.deletePolygonTarget.hidden, false)
    controller.points[0] = [0, 0]
    controller.vertexChanged()
    controller.add()
    assert.equal(controller.drawing, false)
    assert.equal(controller.group, group)
    await controller.save()
    assert.deepEqual(requests, [
      { url: "/walls/vw-spray/holds", method: "POST", polygon: vertices },
      { url: "/walls/vw-spray/holds/H0523", method: "PATCH", polygon: [[0, 0], [2, 1], [2, 2]] }
    ])
    assert.equal(controller.toolbarTarget.hidden, false)

    controller.add()
    controller.addPoint({ ...holdEvent, point: vertices[0] })
    controller.cancel()
    assert.equal(controller.drawing, false)
    assert.deepEqual(controller.points, [])
    assert.equal(controller.addPolygonTarget.disabled, false)
    controller.done()
    assert.equal(controller.active, false)
    assert.equal(controller.toolbarTarget.hidden, true)
    assert.equal(classes.has("is-polygon-editing"), false)
  } finally {
    globalThis.document = previousDocument
    globalThis.fetch = previousFetch
  }
})
