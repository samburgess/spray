class WallAdminsController < ApplicationController
  rescue_from Wall::NotFound, with: :not_found

  def create
    wall = Wall.find(params[:wall_id])
    return head :forbidden unless current_user&.admin?

    email = params.require(:email).to_s.strip.downcase
    user = User.find_by("LOWER(email) = ?", email)
    if user
      WallAdmin.find_or_create_by!(wall_id: wall.id, user: user)
      redirect_to destination(wall), notice: "#{user.name} is now a wall admin."
    else
      redirect_to destination(wall), alert: "That user needs to sign in before you can make them a wall admin."
    end
  end

  def destroy
    wall = Wall.find(params[:wall_id])
    return head :forbidden unless current_user&.admin?

    wall_admin = WallAdmin.find_by!(id: params[:id], wall_id: wall.id)
    wall_admin.destroy!
    redirect_to destination(wall), notice: "Wall admin removed."
  end

  private

  def destination(wall)
    params[:return_to] == "index" ? walls_path : wall_path(wall.id)
  end

  def not_found
    head :not_found
  end
end
