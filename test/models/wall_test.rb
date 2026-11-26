require "test_helper"

class WallTest < ActiveSupport::TestCase
  test "requires a supported image" do
    wall = Wall.new(name: "No photo")
    assert_not wall.valid?
    assert_includes wall.errors[:image], "is required"
  end

  test "accepts a PNG wall image" do
    wall = Wall.new(name: "Good wall")
    wall.image.attach(
      io: File.open(Rails.root.join("test/fixtures/files/demo-wall.png")),
      filename: "demo-wall.png",
      content_type: "image/png"
    )

    assert wall.valid?
  end

  test "accepts the real JPEG spray wall fixture" do
    wall = Wall.new(name: "Real spray wall")
    wall.image.attach(
      io: File.open(Rails.root.join("test/fixtures/files/real-spray-wall.jpeg")),
      filename: "real-spray-wall.jpeg",
      content_type: "image/jpeg"
    )

    assert wall.valid?
  end
end
