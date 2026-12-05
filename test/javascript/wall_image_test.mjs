import { readFile } from "node:fs/promises"
import assert from "node:assert/strict"
import test from "node:test"

const source = (await readFile(new URL("../../app/javascript/controllers/wall_image_controller.js", import.meta.url), "utf8"))
  .replace('import { Controller } from "@hotwired/stimulus"', "class Controller {}")
const { default: WallImage } = await import(`data:text/javascript;base64,${Buffer.from(source).toString("base64")}`)

function controllerFor(image) {
  const controller = new WallImage()
  const classes = new Set(["is-image-loading"])
  const spinner = { hidden: false }
  controller.element = { classList: { add: (name) => classes.add(name), remove: (name) => classes.delete(name) } }
  controller.imageTarget = image
  controller.statusTarget = { hidden: false, querySelector: () => spinner }
  controller.messageTarget = { textContent: "Loading wall image…" }
  return { controller, classes, spinner }
}

test("cached wall image clears its loading state", () => {
  const { controller, classes } = controllerFor({ complete: true, naturalWidth: 100 })
  controller.connect()
  assert.equal(classes.has("is-image-loading"), false)
  assert.equal(controller.statusTarget.hidden, true)
})

test("failed wall image shows an error instead of spinning forever", () => {
  const { controller, classes, spinner } = controllerFor({ complete: true, naturalWidth: 0 })
  controller.connect()
  assert.equal(classes.has("is-image-error"), true)
  assert.equal(spinner.hidden, true)
  assert.equal(controller.messageTarget.textContent, "Wall image could not be loaded.")
})
