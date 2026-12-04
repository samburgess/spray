class WallsController < ApplicationController
  rescue_from Wall::NotFound, with: :not_found

  def index
    @walls = Wall.all
  end

  def show
    @wall = Wall.find(params[:id])
  end

  def map
    wall = Wall.find(params[:id])
    return head :forbidden unless current_user&.admin_of?(wall)

    send_data wall.map_path.binread, type: "application/json", disposition: "attachment", filename: "#{wall.id}.json"
  end

  def update
    wall = Wall.find(params[:id])
    return head :forbidden unless current_user&.admin_of?(wall)

    setting = WallSetting.find_or_initialize_by(wall_id: wall.id)
    if setting.update(name: params.require(:wall).fetch(:name).to_s.strip)
      redirect_to params[:return_to] == "index" ? walls_path : wall_path(wall.id), notice: "Wall renamed."
    else
      redirect_to params[:return_to] == "index" ? walls_path : wall_path(wall.id), alert: setting.errors.full_messages.to_sentence
    end
  end

  private

  def not_found
    head :not_found
  end
end
