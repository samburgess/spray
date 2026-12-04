# Public routes from the original VW Spray wall. Account records stay local to each installation.
Boulder.find_or_create_by!(wall_id: "vw-spray", name: "Eight in the Pink", submitter: "Sam Burgess") do |route|
  route.assign_attributes(
    grade: "V5",
    feet_mode: "set",
    start_hold_ids: %w[H0365],
    hand_foot_hold_ids: %w[H0173 H0289 H0085],
    finish_hold_ids: %w[H0003],
    feet_only_hold_ids: %w[H0464 H0419 H0308],
    created_at: Time.zone.parse("2026-12-04 03:49:46.702 UTC")
  )
end

Circuit.find_or_create_by!(wall_id: "vw-spray", name: "Path of Least Resistance", submitter: "Sam Burgess") do |route|
  route.assign_attributes(
    grade: "5.11a",
    feet_mode: "open",
    start_hold_ids: %w[H0373],
    hand_foot_hold_ids: %w[
      H0278 H0150 H0088 H0031 H0003 H0014 H0022 H0012 H0020 H0049 H0048 H0027 H0104
      H0141 H0167 H0216 H0217 H0186 H0170 H0133 H0161 H0191 H0243 H0246 H0179
    ],
    finish_hold_ids: [],
    feet_only_hold_ids: [],
    created_at: Time.zone.parse("2026-12-04 04:14:14.768 UTC")
  )
end
