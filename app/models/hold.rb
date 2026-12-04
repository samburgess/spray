class Hold
  attr_reader :id, :polygon

  def initialize(data)
    @id = data.fetch("id")
    @polygon = data.fetch("polygon")
  end

  # Keep every vertex and its original precision; SVG scales the image and map together.
  def polygon_points
    polygon.map { |point| point.join(",") }.join(" ")
  end

  def label_position
    [ polygon.sum(&:first).fdiv(polygon.length), polygon.sum(&:last).fdiv(polygon.length) ]
  end
end
