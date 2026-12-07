class GrantVw40Admin < ActiveRecord::Migration[8.1]
  def up
    ids = select_values(<<~SQL)
      SELECT id FROM users
      WHERE provider = 'google_oauth2' AND LOWER(email) = 'saburgess239@gmail.com'
    SQL
    raise "Multiple Google accounts match the VW 40 admin email" if ids.size > 1
    return if ids.empty? # The account receives its initial grant on first sign-in.

    execute <<~SQL
      INSERT INTO wall_admins (wall_id, user_id, created_at, updated_at)
      VALUES ('spray-wall-2', #{connection.quote(ids.first)}, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)
      ON CONFLICT (wall_id, user_id) DO NOTHING
    SQL
  end

  def down
    execute <<~SQL
      DELETE FROM wall_admins
      WHERE wall_id = 'spray-wall-2' AND user_id IN (
        SELECT id FROM users
        WHERE provider = 'google_oauth2' AND LOWER(email) = 'saburgess239@gmail.com'
      )
    SQL
  end
end
