# Wall hold parsing prompt

Analyze the attached climbing-wall crop and return one JSON document only. Do
not include Markdown fences or explanatory prose.

The image is a calibration crop, not the entire wall. Detect every visible
climbing hold whose center lies inside the image. Include partially cropped
holds when their center remains inside the image; otherwise omit them.

## Geometry rules

- Use normalized image coordinates from `0` to `1000` for both axes.
- The origin is the image's top-left corner. X increases right; Y increases down.
- `polygon` must trace the visible silhouette of the physical hold. Use 8–24
  vertices for an ordinary curved hold and more only when genuinely necessary.
- Never use an axis-aligned bounding rectangle as the polygon.
- `bounding_box` is `[top, left, bottom, right]` and must tightly enclose the
  polygon.
- A small jib mounted on a large macro is normally part of that macro. Represent
  the combined physical unit as one hold and trace the union silhouette. If it
  is unclear whether a piece is mounted or separate, keep the most likely
  representation but set `uncertain` to true and ask one specific question in
  `uncertainty_reason`.
- Do not treat bolt heads, screw holes, shadows, highlights, wall seams, or wall
  texture as holds.

## Identity and confidence

- Assign stable keys `H001`, `H002`, ... in reading order: top-to-bottom, then
  left-to-right when vertical positions are similar.
- Confidence measures confidence in both existence and geometry. Dense,
  occluded, cropped, or relationship-ambiguous holds should not receive high
  confidence.
- Use a short, plain color name in `color_hint`.

Return exactly this structure:

```json
{
  "image_width": 330,
  "image_height": 330,
  "coordinate_space": 1000,
  "holds": [
    {
      "stable_key": "H001",
      "polygon": [[120, 80], [145, 65], [180, 70], [195, 95], [188, 130], [150, 140], [122, 118], [110, 95]],
      "bounding_box": [65, 110, 140, 195],
      "confidence": 0.82,
      "uncertain": false,
      "uncertainty_reason": null,
      "color_hint": "blue"
    }
  ]
}
```

Before responding, silently check that every polygon has at least eight points,
all coordinates fall within `0..1000`, keys are unique and sequential, every
bounding box encloses its polygon, and every uncertain hold has a specific
question.
