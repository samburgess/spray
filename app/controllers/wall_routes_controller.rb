class WallRoutesController < ApplicationController
  before_action :set_wall
  before_action :require_user, only: %i[create update]
  rescue_from Wall::NotFound, with: :not_found
  rescue_from ActiveRecord::RecordNotFound, with: :not_found

  def index
    render json: route_model.where(wall_id: @wall.id).order(created_at: :desc, id: :desc).map { |route| route_payload(route) }
  end

  def create
    route = route_model.new(route_params.merge(wall_id: @wall.id, user: current_user, submitter: current_user.name))

    if route.save
      render json: route_payload(route), status: :created
    else
      render json: { errors: route.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def update
    route = route_model.where(wall_id: @wall.id).find(params[:id])
    unless editable_route?(route)
      return render json: { errors: [ "You can only edit your own boulders." ] }, status: :forbidden
    end

    if route.update(route_params)
      render json: route_payload(route)
    else
      render json: { errors: route.errors.full_messages }, status: :unprocessable_entity
    end
  end

  private

  def editable_route?(route)
    route.is_a?(Boulder) && current_user.present? && route.user_id == current_user.id
  end

  def route_payload(route)
    route.payload.merge("editable" => editable_route?(route))
  end

  def set_wall
    @wall = Wall.find(params[:wall_id])
  end

  def route_params
    params.require(route_model.model_name.param_key).permit(:name, :grade, :feet_mode, start_hold_ids: [], hand_foot_hold_ids: [], finish_hold_ids: [], feet_only_hold_ids: [])
  end

  def not_found
    head :not_found
  end
end
