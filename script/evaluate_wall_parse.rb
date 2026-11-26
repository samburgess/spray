#!/usr/bin/env ruby
# frozen_string_literal: true

require "json"
require "pathname"
require "set"

abort "Usage: ruby script/evaluate_wall_parse.rb EXPECTED_JSON ACTUAL_JSON" unless ARGV.length == 2

expected_path, actual_path = ARGV.map { |path| Pathname(path).expand_path }
expected = JSON.parse(expected_path.read).fetch("holds").to_h { |hold| [ hold.fetch("stable_key"), hold ] }
actual = JSON.parse(actual_path.read).fetch("holds").to_h { |hold| [ hold.fetch("stable_key"), hold ] }

expected_keys = expected.keys.to_set
actual_keys = actual.keys.to_set
common_keys = expected_keys & actual_keys
missing_keys = expected_keys - actual_keys
unexpected_keys = actual_keys - expected_keys

precision = actual_keys.empty? ? 0.0 : common_keys.length.to_f / actual_keys.length
recall = expected_keys.empty? ? 0.0 : common_keys.length.to_f / expected_keys.length
inventory_score = precision + recall == 0 ? 0.0 : (2 * precision * recall) / (precision + recall)

def inside_polygon?(x, y, polygon)
  inside = false
  previous = polygon.last

  polygon.each do |current|
    x1, y1 = previous
    x2, y2 = current
    crosses_row = (y1 > y) != (y2 > y)
    boundary_x = crosses_row ? ((x2 - x1) * (y - y1).to_f / (y2 - y1)) + x1 : nil
    inside = !inside if crosses_row && x < boundary_x
    previous = current
  end

  inside
end

def polygon_iou(expected_polygon, actual_polygon, resolution: 250)
  intersection = 0
  union = 0
  step = 1000.0 / resolution

  resolution.times do |row|
    y = (row + 0.5) * step
    resolution.times do |column|
      x = (column + 0.5) * step
      in_expected = inside_polygon?(x, y, expected_polygon)
      in_actual = inside_polygon?(x, y, actual_polygon)
      intersection += 1 if in_expected && in_actual
      union += 1 if in_expected || in_actual
    end
  end

  union.zero? ? 0.0 : intersection.to_f / union
end

geometry_scores = common_keys.to_h do |key|
  [ key, polygon_iou(expected.fetch(key).fetch("polygon"), actual.fetch(key).fetch("polygon")) ]
end
geometry_score = geometry_scores.empty? ? 0.0 : geometry_scores.values.sum / geometry_scores.length

attribute_matches = common_keys.count do |key|
  expected_hold = expected.fetch(key)
  actual_hold = actual.fetch(key)
  expected_hold["color_hint"] == actual_hold["color_hint"] &&
    expected_hold["uncertain"] == actual_hold["uncertain"]
end
attribute_score = common_keys.empty? ? 0.0 : attribute_matches.to_f / common_keys.length
overall_score = (inventory_score + geometry_score + attribute_score) / 3

puts format("Inventory F1: %.2f%%", inventory_score * 100)
puts format("Mean polygon IoU: %.2f%%", geometry_score * 100)
puts format("Attribute agreement: %.2f%%", attribute_score * 100)
puts format("Overall: %.2f%%", overall_score * 100)
puts "Missing: #{missing_keys.to_a.join(', ')}" unless missing_keys.empty?
puts "Unexpected: #{unexpected_keys.to_a.join(', ')}" unless unexpected_keys.empty?

weakest = geometry_scores.min_by { |_key, score| score }
puts format("Weakest geometry: %s at %.2f%% IoU", weakest[0], weakest[1] * 100) if weakest

exit(overall_score >= 0.9995 ? 0 : 1)
