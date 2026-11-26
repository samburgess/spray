# Wall hold correction prompt

Revise the prior hold map using the administrator's correction below. Return a
complete replacement JSON document only, with the same structure and normalized
coordinate system as the prior response. Do not return a patch, commentary, or
Markdown fences.

Preserve a stable key when it still refers to the same physical hold. Retire a
key when its hold is removed; never reassign that retired key to another hold.
Newly discovered holds receive new keys after the highest key already used.

Redraw every affected polygon from the image rather than merely enlarging or
shrinking its previous bounding rectangle. Recheck nearby holds because a merge,
split, occlusion, or missed hold can change more than one object. A mounted jib
that functions as part of a macro should normally be merged into that macro.

Administrator correction:

<PASTE CORRECTION HERE>

Before responding, silently verify uniqueness, coordinate bounds, polygon and
bounding-box consistency, and uncertainty questions.
