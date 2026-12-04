class BouldersController < ApplicationController
  before_action :set_wall
  before_action :require_user, only: :create
  rescue_from Wall::NotFound, with: :not_found

  def index
    render json: Boulder.where(wall_id: @wall.id).order(created_at: :desc, id: :desc).map(&:payload)
  end

  def create
    boulder = current_user.boulders.build(boulder_params.merge(wall_id: @wall.id, submitter: current_user.name))

    if boulder.save
      render json: boulder.payload, status: :created
    else
      render json: { errors: boulder.errors.full_messages }, status: :unprocessable_entity
    end
  end

  private

  def set_wall
    @wall = Wall.find(params[:wall_id])
  end

  def boulder_params
    params.require(:boulder).permit(:name, :grade, start_hold_ids: [], finish_hold_ids: [], feet_only_hold_ids: [])
  end

  def not_found
    head :not_found
  end
end
