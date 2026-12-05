class AscentsController < ApplicationController
  before_action :set_route
  rescue_from Wall::NotFound, ActiveRecord::RecordNotFound, with: :not_found

  def create
    unless current_user
      return redirect_to login_path(return_to: detail_path), alert: "Sign in to log an ascent."
    end

    @ascent = @route.ascents.new(ascent_params.merge(user: current_user))
    if @ascent.save
      redirect_to detail_path, notice: "Ascent logged."
    else
      @ascents = @route.ascents.reject(&:new_record?).sort_by(&:created_at).reverse
      render "routes/show", status: :unprocessable_entity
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

  def detail_path
    @route.is_a?(Boulder) ? wall_boulder_path(@wall.id, @route) : wall_circuit_path(@wall.id, @route)
  end

  def not_found
    head :not_found
  end
end
