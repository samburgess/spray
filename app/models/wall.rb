require "json"

# Saved hold edits are applied over each wall's reviewed JSON map.
class Wall
  class NotFound < StandardError; end
  class InvalidMap < StandardError; end

  attr_reader :id, :name, :image_url, :map_path, :document, :holds

  def self.all
    settings = WallSetting.all.index_by(&:wall_id)
    JSON.parse(Rails.root.join("config/walls.json").read).map { |entry| new(entry, settings[entry.fetch("id")]) }
  end

  def self.find(id)
    all.find { |wall| wall.id == id } || raise(NotFound, "Wall not found")
  end

  def initialize(entry, setting = nil)
    @id = entry.fetch("id")
    @name = setting&.name || entry.fetch("name")
    @image_url = entry.fetch("image")
    @map_path = Rails.root.join("data/walls", entry.fetch("map"))
    @document = JSON.parse(map_path.read)
    validate_map!
    edits = WallHoldEdit.where(wall_id: id).pluck(:hold_id, :polygon, :deleted).to_h do |hold_id, polygon, deleted|
      [ hold_id, { polygon: polygon, deleted: deleted } ]
    end
    @edited_map = false
    document.fetch("holds").reject! do |hold|
      edit = edits[hold.fetch("id")]
      next false unless edit

      @edited_map = true
      if edit[:deleted]
        true
      else
        hold["polygon"] = edit[:polygon]
        hold.delete("bbox_xyxy")
        false
      end
    end
    edits.each do |hold_id, edit|
      next if edit[:deleted]
      next if document.fetch("holds").any? { |hold| hold.fetch("id") == hold_id }

      document.fetch("holds") << { "id" => hold_id, "polygon" => edit[:polygon] }
      @edited_map = true
    end
    document["hold_count"] = document.fetch("holds").size
    @holds = document.fetch("holds").map { |hold| Hold.new(hold) }
  end

  def image_width
    document.fetch("image").fetch("width")
  end

  def image_height
    document.fetch("image").fetch("height")
  end

  def view_box
    "0 0 #{image_width} #{image_height}"
  end

  def optimized_image_srcset
    base = image_url.sub(/\.[^.]+\z/, "")
    variants = [ 1600, image_width ].map { |width| [ "#{base}-#{width}.webp", width ] }.uniq
    return unless variants.all? { |url, _| Rails.root.join("public", url.delete_prefix("/")).file? }

    variants.map { |url, width| "#{url} #{width}w" }.join(", ")
  end

  def admins
    WallAdmin.includes(:user).where(wall_id: id).order(:id)
  end

  def edited_map?
    @edited_map
  end

  def valid_polygon?(polygon)
    polygon.is_a?(Array) && polygon.size >= 3 && polygon.all? do |point|
      point.is_a?(Array) && point.size == 2 && point.all? { |n| n.is_a?(Numeric) && n.finite? } &&
        point[0].between?(0, image_width) && point[1].between?(0, image_height)
    end
  end

  def next_hold_id
    ids = holds.map(&:id) + WallHoldEdit.where(wall_id: id).pluck(:hold_id)
    format("H%04d", ids.map { |hold_id| hold_id.delete_prefix("H").to_i }.max.to_i + 1)
  end

  private

  def validate_map!
    coordinates = document.fetch("coordinate_system")
    unless coordinates.values_at("units", "origin", "x_direction", "y_direction", "vertex_format") ==
        [ "pixels", "top_left", "right", "down", [ "x", "y" ] ]
      raise InvalidMap, "#{id}: expected top-left pixel coordinates"
    end
    unless [ image_width, image_height ].all? { |value| value.is_a?(Integer) && value.positive? }
      raise InvalidMap, "#{id}: image dimensions must be positive integers"
    end
    maps = document.fetch("holds")
    unless maps.is_a?(Array) && maps.any? && maps.size == document.fetch("hold_count")
      raise InvalidMap, "#{id}: hold count does not match the map"
    end
    keys = maps.map { |hold| hold.fetch("id") }
    unless keys.all? { |key| key.is_a?(String) && key.match?(/\AH\d+\z/) } && keys.uniq == keys
      raise InvalidMap, "#{id}: hold IDs must be unique"
    end
    maps.each do |hold|
      polygon = hold.fetch("polygon")
      raise InvalidMap, "#{id}: invalid polygon for #{hold.fetch('id')}" unless valid_polygon?(polygon)
    end
    unless File.file?(Rails.root.join("public", image_url.delete_prefix("/")))
      raise InvalidMap, "#{id}: matching wall image is missing"
    end
  end
end
