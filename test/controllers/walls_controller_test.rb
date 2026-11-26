require "test_helper"

class WallsControllerTest < ActionDispatch::IntegrationTest
  setup do
    wall_records.each do |wall|
      wall.image.attach(
        io: File.open(Rails.root.join("test/fixtures/files/demo-wall.png")),
        filename: "demo-wall.png",
        content_type: "image/png"
      )
    end
  end

  test "lists walls" do
    get walls_url
    assert_response :success
    assert_select "h1", /spray wall/i
  end

  test "shows upload form" do
    get new_wall_url
    assert_response :success
    assert_select "form"
  end

  test "shows review experience" do
    get wall_url(walls(:one))
    assert_response :success
    assert_select "textarea[name='analysis_run[instruction]']"
    assert_select "polygon", minimum: 1
    assert_select "strong", text: "Illustrative demo result."
  end

  test "approves a reviewed wall" do
    post approve_wall_url(walls(:one))
    assert_redirected_to wall_url(walls(:one))
    assert walls(:one).reload.approved?
  end

  private

  def wall_records
    [ walls(:one), walls(:two) ]
  end
end
