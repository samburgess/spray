module Analysis
  class ApplyResult
    def initialize(wall:, result:)
      @wall = wall
      @result = result
    end

    def call
      holds = Array(@result.fetch("holds"))
      raise Intelligence::InvalidResponse, "The provider did not return any holds." if holds.empty?

      Wall.transaction do
        @wall.holds.delete_all
        holds.each_with_index do |attributes, index|
          polygon = normalize_polygon(attributes["polygon"])
          @wall.holds.create!(
            stable_key: attributes["stable_key"].presence || format("H%03d", index + 1),
            polygon: polygon,
            bounding_box: normalize_box(attributes["bounding_box"], polygon),
            confidence: attributes.fetch("confidence", 0.5).to_f.clamp(0, 1),
            review_state: attributes["uncertain"] ? :uncertain : :accepted,
            uncertainty_reason: attributes["uncertainty_reason"].presence,
            color_hint: attributes["color_hint"].presence,
            sort_order: index
          )
        end
      end
    end

    private

    def normalize_polygon(value)
      points = Array(value).filter_map do |point|
        next unless point.is_a?(Array) && point.length >= 2

        [ point[0].to_f.clamp(0, 1000), point[1].to_f.clamp(0, 1000) ]
      end
      raise Intelligence::InvalidResponse, "A hold polygon had fewer than three points." if points.length < 3

      points
    end

    def normalize_box(value, polygon)
      box = Array(value).map { |number| number.to_f.clamp(0, 1000) }
      return box if box.length == 4

      xs = polygon.map(&:first)
      ys = polygon.map(&:last)
      [ ys.min, xs.min, ys.max, xs.max ]
    end
  end
end
