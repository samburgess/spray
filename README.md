# Spray

A catalog of climbing wall photos and their reviewed hold polygons, with shared boulders and circuits that signed-in visitors can create and everyone can browse. The first wall is **VW Spray**, with 522 holds mapped from the original 4032 × 3024 photo.

## Run locally

Requires Ruby 4 and Bundler. Routes are stored in a local SQLite database. Google OAuth credentials are needed to sign in and publish routes.

```sh
bin/setup --skip-server
bin/dev
```

Open http://localhost:3000. Anyone can browse walls, boulders, and circuits. Sign in with Google to publish a route. The left drawer has separate **Boulders** and **Circuits** lists, each with search, filters, and sorting. Use the right **+** drawer to choose the type, name it, choose a V0–V18 boulder grade or 5.8–5.15d circuit grade, and select holds on the photo. At least one start hold is required; regular hand/foot holds and finish holds are optional. Choose **Set feet** to assign optional feet-only holds, or **Open feet** to use any hold for feet. Switching to open feet clears feet-only assignments and disables the feet picker. Saved routes are visible to every visitor using the same app database.

Setup adds the two published VW Spray routes and is safe to rerun. Google accounts and OAuth credentials remain local to each installation.

## Wall admins

Set `SITE_ADMIN_EMAIL` in the app environment to the Google account that should administer every wall. It can edit walls and assign or remove wall admins in each wall's Edit drawer. A user must sign in once before the site admin can assign them. Wall admins see a green badge and Edit button on their wall card, plus an Edit button beside + on the wall page. The Edit drawer lets them rename the wall and download its original hold JSON. Wall names and wall admin assignments are stored in the database; the reviewed JSON remains unchanged.

## Google sign-in

Create a Google OAuth client of type **Web application** in the [Google Cloud Console](https://developers.google.com/identity/protocols/oauth2/web-server#creatingcred). Add the exact address you use in the browser as an authorized redirect URI: for example, `http://localhost:3000/auth/google_oauth2/callback` or `http://127.0.0.1:3100/auth/google_oauth2/callback`. Add `https://YOUR_DOMAIN/auth/google_oauth2/callback` for production. The host, port, and path must match exactly.

Set `GOOGLE_CLIENT_ID` and `GOOGLE_CLIENT_SECRET` in the app process environment before running `bin/dev`. In production, set them as secrets on the host. Never commit the client secret. When credentials are absent, the app remains browsable but shows that Google sign-in is unavailable.

Existing boulders remain visible after this update and default to set feet. Earlier boulders have no linked user; new boulders and circuits require a signed-in account.

## Wall administration

Wall admins can rename their wall, edit hold polygons, and download the current hold JSON. On the wall page, open Wall tools, choose **Edit wall**, then **Edit polygons**. Select an existing hold or choose **Add polygon** in the editor toolbar. After an admin signs in once, grant access with `WALL_ID=vw-spray EMAIL=person@example.com bin/rails wall_admins:grant`. Use `wall_admins:revoke` with the same variables to remove access. Admin assignments and renamed wall settings live in the app database, so each installation manages its own.

For a deployed instance, the production SQLite database must be on persistent storage. The Fly configuration mounts a volume at /rails/storage; create a volume named data before the first deployment. Run a single app Machine when using this SQLite file, since Fly volumes are local to their Machine.

## Wall files

`config/walls.json` lists the walls. Each entry names an image in `public/walls/` and its matching map in `data/walls/`. The map uses the image's original pixel coordinates: `[x, y]`, origin at the top left. Polygon vertices are rendered directly in the image's SVG viewBox, so their detail is preserved.

To add a wall, place the photo and JSON in those directories and add a catalog entry. The app checks IDs, dimensions, vertices, count, and image presence when loading each wall. The JSON download includes any saved polygon edits.

## Verify

```sh
bin/rails test
bin/rails zeitwerk:check
bin/rubocop
```

## Deploy

GitHub Actions runs CI on pull requests and pushes to `main`. After all CI jobs
pass on `main`, the deploy job runs `flyctl deploy` for
`spray-wall-parser-samburgess`. Its app-scoped Fly token is stored in the
repository Actions secret `FLY_API_TOKEN` and must be rotated before expiry.
Deploys use one Machine because the production SQLite database lives on its
attached Fly volume.
