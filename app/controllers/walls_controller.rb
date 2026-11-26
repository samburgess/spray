class WallsController < ApplicationController
  def index
    @walls = Wall.with_attached_image.order(created_at: :desc)
  end

  def new
    @wall = Wall.new
  end

  def create
    @wall = Wall.new(wall_params)

    if @wall.save
      run = @wall.analysis_runs.create!(run_type: :initial, status: :pending)
      ParseWallJob.perform_later(run.id)
      redirect_to @wall, notice: "Wall uploaded. The first pass is underway."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def show
    @wall = Wall.with_attached_image.includes(:holds, :analysis_runs).find(params[:id])
    @analysis_run = @wall.analysis_runs.new
  end

  def approve
    wall = Wall.find(params[:id])
    wall.update!(status: :approved, approved_at: Time.current, last_error: nil)
    redirect_to wall, notice: "Wall approved. Its hold map is ready to use."
  end

  def retry_parse
    wall = Wall.find(params[:id])
    run = wall.analysis_runs.create!(run_type: :initial, status: :pending)
    wall.update!(status: :processing, last_error: nil)
    ParseWallJob.perform_later(run.id)
    redirect_to wall, notice: "Trying the wall again."
  end

  private

  def wall_params
    params.require(:wall).permit(:name, :image)
  end
end
