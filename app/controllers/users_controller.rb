class UsersController < ApplicationController
  def show
    @user = User.find(params[:id])
    @ascents = @user.ascents.includes(:route).order(created_at: :desc, id: :desc)
    previous_url = url_from(request.referer)
    @back_path = previous_url if previous_url && URI.parse(previous_url).path != request.path
    @back_path ||= walls_path
  end
end
