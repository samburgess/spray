class AscentsController < ApplicationController
  before_action :set_route
  rescue_from Wall::NotFound, ActiveRecord::RecordNotFound, with: :not_found

  def create
    unless current_user
      return render json: { errors: [ "Sign in to log an ascent." ] }, status: :unauthorized
    end

    @ascent = @route.ascents.new(ascent_params.merge(user: current_user))
    if @ascent.save
      render json: { grade: @route.average_grade, ascent_count: @route.ascents.size }, status: :created
    else
      render json: { errors: @ascent.errors.full_messages }, status: :unprocessable_entity
    end
  end

  private

  def set_route
    @wall = Wall.find(params[:wall_id])
    model = { "Boulder" => Boulder, "Circuit" => Circuit }.fetch(params[:route_type])
    @route = model.where(wall_id: @wall.id).find(params[:id])
  end

  def ascent_params
    params.fetch(:ascent, {}).permit(:notes, :suggested_grade)
  end

  def not_found
    head :not_found
  end
end
