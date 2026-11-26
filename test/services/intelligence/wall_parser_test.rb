require "test_helper"

class Intelligence::WallParserTest < ActiveSupport::TestCase
  test "prompt requires full silhouettes and omits edge-clipped holds" do
    parser = Intelligence::WallParser.new(wall: walls(:one), analysis_run: analysis_runs(:one))
    prompt = parser.send(:prompt)

    assert_includes prompt, "Omit every hold that touches or crosses an image edge"
    assert_includes prompt, "8 to 24 polygon points"
    assert_includes prompt, "Never return an axis-aligned bounding rectangle"
  end

  test "structured output schema enforces calibrated polygon size" do
    polygon_schema = Intelligence::Provider.result_schema.dig(
      :properties, :holds, :items, :properties, :polygon
    )

    assert_equal 8, polygon_schema[:minItems]
    assert_equal 24, polygon_schema[:maxItems]
  end
end
