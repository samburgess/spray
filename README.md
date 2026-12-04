# Spraymap

A read-only catalog of climbing wall photos and their reviewed hold polygons. The first wall is **VW Spray**, with 522 holds mapped from the original 4032 × 3024 photo.

## Run locally

Requires Ruby 4 and Bundler. No database, storage service, or API key is needed.

```sh
bundle install
bin/dev
```

Open `http://localhost:3000`. Select a wall to see the full photo with its hold outlines. Select a hold to see its number, or download the wall JSON from the list.

## Wall files

`config/walls.json` lists the walls. Each entry names an image in `public/walls/` and its matching map in `data/walls/`. The map uses the image's original pixel coordinates: `[x, y]`, origin at the top left. Polygon vertices are rendered directly in the image's SVG viewBox, so their detail is preserved.

To add a wall, place the photo and JSON in those directories and add a catalog entry. The app checks IDs, dimensions, vertices, count, and image presence when loading each wall. The JSON download is the exact reviewed source file.

## Verify

```sh
bin/rails test
bin/rails zeitwerk:check
bin/rubocop
```
