require "test_helper"

class WallsControllerTest < ActionDispatch::IntegrationTest
  test "lists the reviewed wall and its JSON" do
    get walls_url

    assert_response :success
    assert_select "title", "Walls · Spray"
    assert_select "meta[name='application-name'][content='Spray']"
    assert_select "header", text: /Spray/
    assert_select "h1", "Walls"
    assert_select "h2", "VW Spray"
    assert_select "a[href=?]", map_wall_path("vw-spray"), text: "Download JSON"
    assert_select "a", text: /Add wall/, count: 0
  end

  test "shows all holds in the original image coordinate system" do
    get wall_url("vw-spray")

    assert_response :success
    assert_select "svg[viewBox='0 0 4032 3024']"
    assert_select "polygon", count: 522
    assert_select "main h1", count: 0
    assert_select "button[aria-controls='boulders-drawer']"
    assert_select "a[aria-label='Sign in to add boulder']"
    assert_select "button[data-action='wall-map#toggleOutlines'][aria-pressed='true']", text: "Hide outlines"
    assert_select "form[data-action='submit->wall-map#saveBoulder']"
  end

  test "downloads the exact reviewed JSON file" do
    get map_wall_url("vw-spray")

    assert_response :success
    assert_equal "application/json", response.media_type
    assert_equal Rails.root.join("data/walls/vw-spray.json").binread, response.body
  end

  test "does not expose onboarding endpoints" do
    get "/walls/new"
    assert_response :not_found

    post "/walls"
    assert_response :not_found
  end
end
