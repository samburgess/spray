import { readFile } from "node:fs/promises"
import assert from "node:assert/strict"
import test from "node:test"

const source = (await readFile(new URL("../../app/javascript/controllers/wall_map_controller.js", import.meta.url), "utf8"))
  .replace('import { Controller } from "@hotwired/stimulus"', 'class Controller {}')
const { default: WallMap } = await import(`data:text/javascript;base64,${Buffer.from(source).toString("base64")}`)

test("outline controls stay in sync inside and outside polygon editing", () => {
  const controller = new WallMap()
  const classes = new Set(["outlines-hidden", "is-polygon-editing"])
  controller.element = { classList: { toggle(name) { classes.has(name) ? classes.delete(name) : classes.add(name); return classes.has(name) } } }
  const button = () => ({ textContent: "Show outlines", setAttribute(name, value) { this[name] = value } })
  controller.outlinesToggleTargets = [button(), button()]

  controller.toggleOutlines()
  assert.equal(classes.has("outlines-hidden"), false)
  assert.deepEqual(controller.outlinesToggleTargets.map(({ textContent }) => textContent), ["Hide outlines", "Hide outlines"])
  assert.deepEqual(controller.outlinesToggleTargets.map((target) => target["aria-pressed"]), ["true", "true"])

  controller.toggleOutlines()
  assert.equal(classes.has("outlines-hidden"), true)
  assert.deepEqual(controller.outlinesToggleTargets.map(({ textContent }) => textContent), ["Show outlines", "Show outlines"])
})
