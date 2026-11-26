# Wall parser calibration

This directory isolates the hold-detection problem from the Rails application.
The golden micro crop is small enough to inspect every hold, while still
including a macro with a mounted jib, occlusion, cropped holds, and varied hold
sizes. The larger calibration crop is the next difficulty level.

## Iteration loop

1. Attach `fixtures/micro_crop.jpeg` to a vision-capable model.
2. Send the contents of `initial_prompt.md` with the image.
3. Save the model's JSON-only response, for example as `outputs/crop-pass-1.json`.
4. Render and validate it:

   ```sh
   ruby script/review_wall_parse.rb \
     experiments/wall_parser/fixtures/micro_crop.jpeg \
     outputs/crop-pass-1.json \
     outputs/crop-pass-1.html
   ```

5. Open the generated HTML and inspect the outlines with labels hidden first.
6. Describe concrete mistakes and send the image, prior JSON, and
   `correction_prompt.md` back to the model. Each correction response must be a
   complete replacement document.
7. Measure the candidate against the reviewed golden result:

   ```sh
   ruby script/evaluate_wall_parse.rb \
     experiments/wall_parser/fixtures/micro_crop.golden.json \
     outputs/crop-pass-1.json
   ```

For this fixture, 100% means the candidate has the same 15 physical holds,
macro/jib grouping, uncertainty decisions, color labels, and polygons as the
reviewed golden document. Polygon quality is reported as mean intersection over
union, so geometry regressions remain visible even when the hold count matches.

The renderer uses the same normalized `0..1000` coordinate space expected by
the application, but it does not depend on Rails or a database.

## What counts as a successful baseline

- Every visible hold is represented exactly once.
- Outlines follow hold silhouettes; bounding rectangles are not accepted as
  polygons.
- Mounted jibs that function as part of a macro are merged with that macro.
- Separate nearby holds stay separate, even when they overlap visually.
- Occluded or ambiguous relationships are marked uncertain instead of guessed.
- Stable keys remain attached to the same physical holds across revisions.

Once the micro crop remains at 100%, repeat the process with
`fixtures/calibration_crop.jpeg` before expanding to the full wall.
