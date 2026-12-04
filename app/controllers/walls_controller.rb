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
    send_data wall.map_path.binread, type: "application/json", disposition: "attachment", filename: "#{wall.id}.json"
  end

  private

  def not_found
    head :not_found
  end
end
