namespace :wall_admins do
  desc "Grant a signed-in user admin access to a wall (WALL_ID and EMAIL required)"
  task grant: :environment do
    wall = Wall.find(ENV.fetch("WALL_ID"))
    user = User.find_by!(email: ENV.fetch("EMAIL").strip.downcase)
    WallAdmin.find_or_create_by!(wall_id: wall.id, user: user)
    puts "#{user.email} is an admin of #{wall.name}."
  end

  desc "Remove a user's admin access to a wall (WALL_ID and EMAIL required)"
  task revoke: :environment do
    wall = Wall.find(ENV.fetch("WALL_ID"))
    user = User.find_by!(email: ENV.fetch("EMAIL").strip.downcase)
    WallAdmin.find_by(wall_id: wall.id, user: user)&.destroy!
    puts "#{user.email} is no longer an admin of #{wall.name}."
  end
end
