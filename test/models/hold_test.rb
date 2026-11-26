require "test_helper"

class HoldTest < ActiveSupport::TestCase
  test "formats normalized polygon points for the overlay" do
    assert_equal "10.0,10.0 50.0,10.0 50.0,50.0 10.0,50.0", holds(:one).polygon_points
  end

  test "confidence percentage is readable" do
    assert_equal 65, holds(:one).confidence_percent
  end
end
