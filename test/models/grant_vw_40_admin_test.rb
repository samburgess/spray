require "test_helper"
require Rails.root.join("db/migrate/20261206220000_grant_vw_40_admin")

class GrantVw40AdminTest < ActiveSupport::TestCase
  test "backfills the existing Google account once and rolls back only its VW 40 grant" do
    sam = User.create!(provider: "google_oauth2", uid: "sam", email: "Sam@example.com", name: "Sam")
    sam.update!(email: "SABurgess239@gmail.com")
    other = User.create!(provider: "google_oauth2", uid: "other", email: "other@example.com", name: "Other")
    sam.wall_admins.create!(wall_id: "vw-spray")
    other.wall_admins.create!(wall_id: "spray-wall-2")

    migration = GrantVw40Admin.new
    assert_difference -> { WallAdmin.count }, 1 do
      2.times { migration.migrate(:up) }
    end
    assert sam.wall_admins.exists?(wall_id: "spray-wall-2")

    migration.migrate(:down)
    assert_equal [ "vw-spray" ], sam.wall_admins.pluck(:wall_id)
    assert_equal [ "spray-wall-2" ], other.wall_admins.pluck(:wall_id)
  end
end
