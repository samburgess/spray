class UsersController < ApplicationController
  def show
    @user = User.find(params[:id])
    @ascents = @user.ascents.includes(:route).order(created_at: :desc, id: :desc)
  end
end
