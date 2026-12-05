class SessionsController < ApplicationController
  def new
    return_path = params[:return_to]
    session[:return_to] = return_path if return_path.is_a?(String) && return_path.match?(%r{\A/walls/[a-z0-9-]+(?:/(?:boulders|circuits)/\d+)?\z})
  end

  def create
    auth = request.env["omniauth.auth"]
    unless auth&.provider == "google_oauth2" && auth.uid.present? && auth.info&.email.present?
      redirect_to login_path, alert: "Google sign-in could not be completed."
      return
    end

    user = User.find_or_initialize_by(provider: auth.provider, uid: auth.uid)
    user.name = auth.info.name.presence || auth.info.email.split("@").first
    user.email = auth.info.email
    unless user.save
      redirect_to login_path, alert: "Google sign-in could not be completed."
      return
    end

    destination = session[:return_to] || walls_path
    reset_session
    session[:user_id] = user.id
    redirect_to destination, notice: "Signed in as #{user.name}."
  end

  def failure
    redirect_to login_path, alert: "Google sign-in was cancelled or failed. Please try again."
  end

  def destroy
    reset_session
    redirect_to walls_path, notice: "Signed out."
  end
end
