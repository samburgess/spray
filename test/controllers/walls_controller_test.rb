require "test_helper"

class WallsControllerTest < ActionDispatch::IntegrationTest
  test "lists the reviewed wall without admin controls for visitors" do
    get walls_url

    assert_response :success
    assert_select "title", "Walls · Spray"
    assert_select "meta[name='application-name'][content='Spray']"
    assert_select "header", count: 0
    assert_select "a[aria-label='Sign in with Google'][href=?]", login_path
    assert_select "h1", "Walls"
    assert_select "p", text: "Your walls", count: 0
    assert_select "p", text: /Choose a wall/, count: 0
    assert_select "h2", "VW Spray"
    assert_select "template[data-wall-preview] picture source[type='image/webp'][srcset*='IMG_3277-1600.webp']", count: 1
    assert_select "article" do |cards|
      cards.each do |card|
        assert_select card, "template[data-wall-preview] img[src][data-turbo-temporary]", count: 1
        assert_empty card.xpath(".//img[@src and not(ancestor::template or ancestor::noscript)]")
      end
    end
    assert_select "a[href=?]", map_wall_path("vw-spray"), count: 0
    assert_select "button", text: "Edit", count: 0
    assert_select "a", text: /Add wall/, count: 0
  end

  test "shows all holds in the original image coordinate system" do
    get wall_url("vw-spray")

    assert_response :success
    assert_select "svg[viewBox='0 0 4032 3024']"
    assert_select "picture source[type='image/webp'][srcset*='IMG_3277-1600.webp']"
    assert_select "img[fetchpriority='high']"
    assert_select "polygon", count: 522
    assert_select "main h1", count: 0
    assert_select "button[aria-controls='boulders-drawer']"
    assert_select "button[aria-controls='boulders-drawer']", text: /Routes/, count: 0
    assert_select "input[placeholder]", count: 0
    assert_select "a[aria-label='Sign in to add route']"
    assert_select ".wall-canvas.outlines-hidden"
    assert_select "button[data-action='wall-map#toggleOutlines'][aria-pressed='false']", text: "Show outlines"
    assert_select ".wall-side-widget summary[aria-label='Open wall tools'] svg"
    assert_select "[data-wall-map-circuits-url-value=?]", wall_circuits_path("vw-spray")
    assert_select "button[data-route-type='circuit']", "Circuits"
    assert_select "[data-wall-map-target='composeTypeButton']", count: 2
    assert_select "button[data-wall-map-target='composeTypeButton'][data-route-type='boulder'][aria-pressed='true']", "Boulder"
    assert_select "button[data-wall-map-target='composeTypeButton'][data-route-type='circuit'][aria-pressed='false']", "Circuit"
    assert_select "[data-wall-map-target='nameLabel']", "Boulder name"
    assert_select "[data-wall-map-target='gradeLabel']", "Boulder grade"
    assert_select "select[data-wall-map-target='gradeInput'] option[value='V18']", "V18"
    assert_select "button[data-role='handFoot']", count: 0
    assert_select "button[data-role='start'][aria-pressed='false']"
    assert_select "select[data-wall-map-target='typeInput']", count: 0
    assert_select "select[data-wall-map-target='feetModeInput'] option[value='open']", "Open feet"
    assert_select "form[data-action='submit->wall-map#saveRoute']"
    assert_select ".drawer-grip-label", count: 0
    assert_select ".drawer-hint", count: 0
    assert_select ".drawer-error[role='alert']"
  end

  test "admin sees edit controls and can download the exact reviewed JSON" do
    sign_in_as_google
    WallAdmin.create!(wall_id: "vw-spray", user: User.find_by!(email: "alex@example.com"))

    get walls_url
    assert_select "span", text: "Admin"
    assert_select "button[data-action='wall-settings#open']", text: "Edit"
    assert_select "a[href=?]", map_wall_path("vw-spray"), count: 1

    get wall_url("vw-spray")
    assert_select "button[aria-label='Edit wall'][aria-controls='wall-settings-vw-spray']"
    assert_select "aside#wall-settings-vw-spray"

    get map_wall_url("vw-spray")

    assert_response :success
    assert_equal "application/json", response.media_type
    assert_equal Rails.root.join("data/walls/vw-spray.json").binread, response.body
  end

  test "only a wall admin can download or rename" do
    get map_wall_url("vw-spray")
    assert_response :forbidden
    patch wall_url("vw-spray"), params: { wall: { name: "New name" } }
    assert_response :forbidden

    sign_in_as_google
    get map_wall_url("vw-spray")
    assert_response :forbidden
    patch wall_url("vw-spray"), params: { wall: { name: "New name" } }
    assert_response :forbidden

    WallAdmin.create!(wall_id: "vw-spray", user: User.find_by!(email: "alex@example.com"))
    patch wall_url("vw-spray"), params: { wall: { name: "Renamed wall" }, return_to: "index" }
    assert_redirected_to walls_path
    follow_redirect!
    assert_select "h2", "Renamed wall"
    assert_equal "Renamed wall", Wall.find("vw-spray").name
  end

  test "does not expose onboarding endpoints" do
    get "/walls/new"
    assert_response :not_found

    post "/walls"
    assert_response :not_found
  end
end
