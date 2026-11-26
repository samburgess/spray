#!/usr/bin/env ruby
# frozen_string_literal: true

require "base64"
require "cgi"
require "json"
require "pathname"

abort "Usage: ruby script/review_wall_parse.rb IMAGE RESULT_JSON [OUTPUT_HTML]" unless (2..3).cover?(ARGV.length)

image_path = Pathname(ARGV[0]).expand_path
json_path = Pathname(ARGV[1]).expand_path
output_path = Pathname(ARGV[2] || json_path.sub_ext(".html")).expand_path

abort "Image not found: #{image_path}" unless image_path.file?
abort "JSON not found: #{json_path}" unless json_path.file?

document = JSON.parse(json_path.read)
holds = document.fetch("holds")
abort "holds must be an array" unless holds.is_a?(Array)
abort "holds must not be empty" if holds.empty?

errors = []
keys = []

holds.each_with_index do |hold, index|
  label = hold["stable_key"] || "hold at index #{index}"
  keys << hold["stable_key"]
  errors << "#{label}: stable_key is required" unless hold["stable_key"].is_a?(String) && !hold["stable_key"].empty?
  errors << "#{label}: stable_key must look like H001" unless hold["stable_key"]&.match?(/\AH\d{3,}\z/)

  polygon = hold["polygon"]
  if !polygon.is_a?(Array) || polygon.length < 8
    errors << "#{label}: polygon must contain at least eight silhouette points"
  else
    polygon.each_with_index do |point, point_index|
      valid = point.is_a?(Array) && point.length == 2 && point.all? { |number| number.is_a?(Numeric) && number.between?(0, 1000) }
      errors << "#{label}: polygon point #{point_index} must be two numbers in 0..1000" unless valid
    end
    errors << "#{label}: polygon is an axis-aligned rectangle, not a traced silhouette" if polygon.length == 4 && polygon.map(&:first).uniq.length == 2 && polygon.map(&:last).uniq.length == 2

    box = hold["bounding_box"]
    if !box.is_a?(Array) || box.length != 4 || !box.all? { |number| number.is_a?(Numeric) && number.between?(0, 1000) }
      errors << "#{label}: bounding_box must be [top, left, bottom, right] in 0..1000"
    else
      xs = polygon.map(&:first)
      ys = polygon.map(&:last)
      expected_box = [ ys.min, xs.min, ys.max, xs.max ]
      errors << "#{label}: bounding_box does not tightly enclose polygon" unless box.zip(expected_box).all? { |actual, expected| (actual - expected).abs <= 2 }
    end
  end

  confidence = hold["confidence"]
  errors << "#{label}: confidence must be a number in 0..1" unless confidence.is_a?(Numeric) && confidence.between?(0, 1)
  errors << "#{label}: uncertain must be true or false" unless [ true, false ].include?(hold["uncertain"])
  if hold["uncertain"] && (!hold["uncertainty_reason"].is_a?(String) || hold["uncertainty_reason"].strip.empty?)
    errors << "#{label}: uncertain holds require uncertainty_reason"
  end
end

keys.compact.tally.each { |key, count| errors << "#{key}: duplicate stable_key" if count > 1 }

unless errors.empty?
  warn "Invalid wall parse (#{errors.length} #{errors.length == 1 ? 'error' : 'errors'}):"
  errors.each { |error| warn "- #{error}" }
  exit 1
end

mime_type = case image_path.extname.downcase
when ".jpg", ".jpeg" then "image/jpeg"
when ".png" then "image/png"
when ".webp" then "image/webp"
else abort "Unsupported image type: #{image_path.extname}"
end
image_data = "data:#{mime_type};base64,#{Base64.strict_encode64(image_path.binread)}"

polygon_markup = holds.map do |hold|
  key = CGI.escapeHTML(hold.fetch("stable_key"))
  points = hold.fetch("polygon").map { |x, y| "#{x},#{y}" }.join(" ")
  center_x = hold.fetch("polygon").sum { |point| point[0].to_f } / hold.fetch("polygon").length
  center_y = hold.fetch("polygon").sum { |point| point[1].to_f } / hold.fetch("polygon").length
  uncertain_class = hold["uncertain"] ? " uncertain" : ""
  metadata = CGI.escapeHTML(JSON.generate({
    key: hold["stable_key"],
    confidence: hold["confidence"],
    color: hold["color_hint"],
    uncertain: hold["uncertain"],
    reason: hold["uncertainty_reason"]
  }))

  <<~SVG
    <g class="hold#{uncertain_class}" data-metadata="#{metadata}" tabindex="0">
      <polygon points="#{points}" vector-effect="non-scaling-stroke"></polygon>
      <text x="#{center_x}" y="#{center_y}" text-anchor="middle" dominant-baseline="central">#{key}</text>
    </g>
  SVG
end.join

uncertain_count = holds.count { |hold| hold["uncertain"] }
average_confidence = holds.sum { |hold| hold["confidence"].to_f } / holds.length

html = <<~HTML
  <!doctype html>
  <html lang="en">
  <head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Wall parse review</title>
    <style>
      :root { color-scheme: dark; font-family: ui-sans-serif, system-ui, sans-serif; background: #0b0d0c; color: #f5f5f4; }
      * { box-sizing: border-box; }
      body { margin: 0; padding: 24px; }
      main { width: min(1180px, 100%); margin: 0 auto; }
      header, .toolbar { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 16px; }
      h1 { margin: 0; font-size: clamp(1.5rem, 4vw, 2.25rem); }
      .stats { color: #a8a29e; }
      .toolbar { margin: 20px 0 12px; justify-content: flex-start; }
      button { min-height: 44px; border: 1px solid #44403c; border-radius: 10px; background: #1c1917; color: inherit; padding: 8px 14px; cursor: pointer; }
      button[aria-pressed="true"] { border-color: #bef264; color: #d9f99d; }
      .workspace { display: grid; grid-template-columns: minmax(0, 1fr) 280px; gap: 18px; align-items: start; }
      .stage { position: relative; overflow: hidden; border: 1px solid #292524; border-radius: 14px; background: black; }
      .stage img { display: block; width: 100%; height: auto; }
      svg { position: absolute; inset: 0; width: 100%; height: 100%; }
      polygon { fill: rgba(190, 242, 100, .08); stroke: #bef264; stroke-width: 2; cursor: pointer; }
      .uncertain polygon { fill: rgba(251, 191, 36, .12); stroke: #fbbf24; stroke-dasharray: 7 5; }
      .hold:hover polygon, .hold.selected polygon { fill: rgba(255, 255, 255, .25); stroke: white; stroke-width: 4; }
      text { display: none; paint-order: stroke; stroke: #0b0d0c; stroke-width: 7px; fill: white; font-size: 24px; font-weight: 800; pointer-events: none; }
      .show-labels text { display: block; }
      .hide-outlines polygon { display: none; }
      aside { border: 1px solid #292524; border-radius: 14px; padding: 18px; background: #111311; min-height: 180px; }
      aside h2 { margin: 0 0 12px; font-size: 1rem; }
      aside p { margin: 7px 0; color: #d6d3d1; line-height: 1.45; overflow-wrap: anywhere; }
      .hint { color: #78716c; }
      @media (max-width: 760px) { body { padding: 14px; } .workspace { grid-template-columns: 1fr; } }
    </style>
  </head>
  <body>
    <main>
      <header>
        <div><h1>Wall parse review</h1><div class="stats">#{holds.length} holds · #{uncertain_count} uncertain · #{(average_confidence * 100).round}% average confidence</div></div>
      </header>
      <div class="toolbar">
        <button id="outlines" aria-pressed="true">Outlines</button>
        <button id="labels" aria-pressed="false">Labels</button>
      </div>
      <div class="workspace">
        <div class="stage">
          <img src="#{image_data}" alt="Calibration wall crop">
          <svg id="overlay" viewBox="0 0 1000 1000" preserveAspectRatio="none" aria-label="Detected hold outlines">#{polygon_markup}</svg>
        </div>
        <aside id="details"><h2>Inspect a hold</h2><p class="hint">Select an outline to see its ID, confidence, color, and uncertainty question.</p></aside>
      </div>
    </main>
    <script>
      const overlay = document.querySelector('#overlay');
      const details = document.querySelector('#details');
      const toggle = (button, className) => button.addEventListener('click', () => {
        const next = button.getAttribute('aria-pressed') !== 'true';
        button.setAttribute('aria-pressed', String(next));
        overlay.classList.toggle(className, next);
      });
      toggle(document.querySelector('#labels'), 'show-labels');
      document.querySelector('#outlines').addEventListener('click', event => {
        const next = event.currentTarget.getAttribute('aria-pressed') !== 'true';
        event.currentTarget.setAttribute('aria-pressed', String(next));
        overlay.classList.toggle('hide-outlines', !next);
      });
      document.querySelectorAll('.hold').forEach(hold => {
        const select = () => {
          document.querySelectorAll('.hold.selected').forEach(item => item.classList.remove('selected'));
          hold.classList.add('selected');
          const data = JSON.parse(hold.dataset.metadata);
          const reason = data.reason ? `<p><strong>Question:</strong> ${data.reason}</p>` : '';
          details.innerHTML = `<h2>${data.key}</h2><p><strong>Confidence:</strong> ${Math.round(data.confidence * 100)}%</p><p><strong>Color:</strong> ${data.color || 'unknown'}</p><p><strong>Uncertain:</strong> ${data.uncertain ? 'yes' : 'no'}</p>${reason}`;
        };
        hold.addEventListener('click', select);
        hold.addEventListener('keydown', event => { if (event.key === 'Enter' || event.key === ' ') select(); });
      });
    </script>
  </body>
  </html>
HTML

output_path.dirname.mkpath
output_path.write(html)

snapshot_markup = holds.map do |hold|
  points = hold.fetch("polygon").map { |x, y| "#{x},#{y}" }.join(" ")
  color = hold["uncertain"] ? "#fbbf24" : "#bef264"
  dash = hold["uncertain"] ? " stroke-dasharray=\"10 7\"" : ""
  %(<polygon points="#{points}" fill="#{color}" fill-opacity="0.08" stroke="#{color}" stroke-width="3"#{dash}/>)
end.join("\n")
snapshot_path = output_path.sub_ext(".svg")
snapshot_path.write(<<~SVG)
  <svg xmlns="http://www.w3.org/2000/svg" width="1000" height="1000" viewBox="0 0 1000 1000">
    <image href="#{image_data}" width="1000" height="1000" preserveAspectRatio="none"/>
    #{snapshot_markup}
  </svg>
SVG

puts "Valid parse: #{holds.length} holds, #{uncertain_count} uncertain, #{(average_confidence * 100).round}% average confidence"
puts "Review written to #{output_path}"
puts "Snapshot written to #{snapshot_path}"
