# app/controllers/admin/dashboard_controller.rb
class Admin::DashboardController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_admin
  
  def index
    if current_user.is_department_admin? && !current_user.is_labour_staff?
      render :department_dashboard
    else
      render :labour_dashboard
    end
  end
  
  private
  
  def ensure_admin
    unless current_user.is_a?(Admin)
      redirect_to root_path, alert: "Access denied. Admins only."
    end
  end
end