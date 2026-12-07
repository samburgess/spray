class WallHoldsController < ApplicationController
  rescue_from Wall::NotFound, with: :not_found

  def create
    wall = Wall.find(params[:wall_id])
    return head :forbidden unless current_user&.admin_of?(wall)

    edit = WallHoldEdit.new(wall_id: wall.id, hold_id: wall.next_hold_id, polygon: params[:polygon])
    if edit.valid?
      edit.save!
      render json: { id: edit.hold_id, polygon: edit.polygon }, status: :created
    else
      render json: { errors: edit.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def update
    wall = Wall.find(params[:wall_id])
    return head :forbidden unless current_user&.admin_of?(wall)

    hold = wall.holds.find { |item| item.id == params[:id] }
    return head :not_found unless hold

    edit = WallHoldEdit.new(wall_id: wall.id, hold_id: hold.id, polygon: params[:polygon])
    if edit.valid?
      WallHoldEdit.upsert(
        { wall_id: edit.wall_id, hold_id: edit.hold_id, polygon: edit.polygon },
        unique_by: %i[wall_id hold_id]
      )
      render json: { id: hold.id, polygon: edit.polygon }
    else
      render json: { errors: edit.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def destroy
    wall = Wall.find(params[:wall_id])
    return head :forbidden unless current_user&.admin_of?(wall)

    hold = wall.holds.find { |item| item.id == params[:id] }
    return head :not_found unless hold

    WallHoldEdit.upsert(
      { wall_id: wall.id, hold_id: hold.id, polygon: hold.polygon, deleted: true },
      unique_by: %i[wall_id hold_id]
    )
    head :no_content
  end

  private

  def not_found
    head :not_found
  end
end
