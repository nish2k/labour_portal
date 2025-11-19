# app/controllers/admin/departments_controller.rb
class Admin::DepartmentsController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_admin
  before_action :set_department, only: [:show]
  
  def index
    @departments = Department.includes(:admins).order(:name)
  end
  
  def show
    @admins = @department.admins.order(:role, :full_name)
  end
  
  private
  
  def set_department
    @department = Department.find(params[:id])
  end
  
  def ensure_admin
    unless current_user.is_a?(Admin)
      redirect_to root_path, alert: "Access denied."
    end
  end
end