# Full-wall hold parsing prompt

Analyze the attached 1170×936 climbing-wall photograph and return one JSON
document only. Do not include Markdown fences or explanatory prose.

Detect every distinct usable climbing hold whose complete outer silhouette is
visible. Omit every hold touching or crossing any image edge, even if most of
the hold is visible.

## Geometry

- Normalize both axes to `0..1000`; the origin is top-left.
- Trace each visible outer silhouette with 8–24 points. Never use an
  axis-aligned bounding rectangle as a polygon.
- `bounding_box` is `[top, left, bottom, right]` and tightly encloses the
  polygon.
- A jib mounted on a macro is normally part of that macro. Return one physical
  hold and trace only the combined unit's outer silhouette, not the internal
  boundary between macro and jib.
- Do not count bolt heads, screw holes, shadows, highlights, seams, tape, chalk,
  logos, or wall texture as holds.
- Wall volumes are wall surfaces. Holds mounted on a volume remain holds.

## Identity and review

- Assign `H001`, `H002`, ... in reading order: top-to-bottom and then
  left-to-right for similar heights.
- Confidence covers both existence and polygon accuracy.
- Use `uncertain: true` for interior occlusion, ambiguous touching holds, or an
  unclear macro/jib relationship. Ask one specific administrator question in
  `uncertainty_reason`.
- Edge-clipped holds are omitted rather than marked uncertain.
- Use an empty string for accepted holds' `uncertainty_reason` and for an
  unknown `color_hint`.

Return exactly:

```json
{
  "holds": [
    {
      "stable_key": "H001",
      "polygon": [[120, 80], [145, 65], [180, 70], [195, 95], [188, 130], [150, 140], [122, 118], [110, 95]],
      "bounding_box": [65, 110, 140, 195],
      "confidence": 0.82,
      "uncertain": false,
      "uncertainty_reason": "",
      "color_hint": "blue"
    }
  ]
}
```

Before responding, silently verify that every included hold is fully in frame,
every physical hold appears exactly once, every polygon contains 8–24 points,
all coordinates are in range, bounding boxes enclose their polygons, and every
uncertain hold has one specific question.
