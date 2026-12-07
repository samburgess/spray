class WallRoutesController < ApplicationController
  before_action :set_wall
  before_action :require_user, only: %i[create update destroy]
  rescue_from Wall::NotFound, with: :not_found
  rescue_from ActiveRecord::RecordNotFound, with: :not_found

  def index
    render json: route_model.where(wall_id: @wall.id).includes(:ascents).order(created_at: :desc, id: :desc).map { |route| route_payload(route) }
  end

  def show
    @route = route_model.where(wall_id: @wall.id).includes(ascents: :user).find(params[:id])
    @ascents = @route.ascents.sort_by(&:created_at).reverse
    render "routes/show"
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

  def destroy
    route = route_model.where(wall_id: @wall.id).find(params[:id])
    unless editable_route?(route)
      return render json: { errors: [ "You can only delete your own boulders." ] }, status: :forbidden
    end

    route.destroy!
    head :no_content
  end

  private

  def editable_route?(route)
    route.is_a?(Boulder) && current_user.present? && route.user_id == current_user.id
  end

  def route_payload(route)
    detail_url = route.is_a?(Boulder) ? wall_boulder_path(@wall.id, route) : wall_circuit_path(@wall.id, route)
    ascents_url = route.is_a?(Boulder) ? wall_boulder_ascents_path(@wall.id, route) : wall_circuit_ascents_path(@wall.id, route)
    route.payload.merge("editable" => editable_route?(route), "detail_url" => detail_url,
      "ascents_url" => ascents_url, "login_url" => login_path(return_to: wall_path(@wall.id)),
      "can_log_ascent" => current_user.present?)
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
