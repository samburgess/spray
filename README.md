# Spraymap

A catalog of climbing wall photos and their reviewed hold polygons, with shared boulders that visitors can create and browse. The first wall is **VW Spray**, with 522 holds mapped from the original 4032 × 3024 photo.

## Run locally

Requires Ruby 4 and Bundler. Boulders are stored in a local SQLite database; no external service or API key is needed.

```sh
bin/setup --skip-server
bin/dev
```

Open http://localhost:3000. Select a wall to see the full photo with its hold outlines. Use the left drawer to browse, search, filter, and sort boulders. Use the right **+** drawer to name a boulder, choose a V0–V17 grade, enter a submitter, and select holds on the photo. Select at least one start hold (green); finish (pink) and feet-only (orange) holds are optional. Saved boulders are visible to every visitor using the same app database. Download the wall's original hold JSON from the wall list.

For a deployed instance, the production SQLite database must be on persistent storage. The Fly configuration mounts a volume at /rails/storage; create a volume named data before the first deployment. Run a single app Machine when using this SQLite file, since Fly volumes are local to their Machine.

## Wall files

`config/walls.json` lists the walls. Each entry names an image in `public/walls/` and its matching map in `data/walls/`. The map uses the image's original pixel coordinates: `[x, y]`, origin at the top left. Polygon vertices are rendered directly in the image's SVG viewBox, so their detail is preserved.

To add a wall, place the photo and JSON in those directories and add a catalog entry. The app checks IDs, dimensions, vertices, count, and image presence when loading each wall. The JSON download is the exact reviewed source file.

## Verify

```sh
bin/rails test
bin/rails zeitwerk:check
bin/rubocop
```
