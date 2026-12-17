// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"

function loadWallPreviews() {
  if (document.readyState !== "complete") return
  const previews = document.querySelectorAll("template[data-wall-preview]")
  if (!previews.length) return

  function insertPhotos() {
    for (const preview of previews) {
      if (preview.isConnected && !preview.parentElement.querySelector(":scope > picture, :scope > img")) {
        preview.after(preview.content.cloneNode(true))
      }
    }
  }

  // Give the completed page a paint before either photo can start fetching.
  requestAnimationFrame(() => requestAnimationFrame(insertPhotos))
}

if (document.readyState === "complete") loadWallPreviews()
else window.addEventListener("load", loadWallPreviews, { once: true })
document.addEventListener("turbo:load", loadWallPreviews)
