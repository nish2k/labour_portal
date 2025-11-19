# app/controllers/admin/admins_controller.rb
class Admin::AdminsController < ApplicationController
  include Admin::AdminsHelper 
  before_action :authenticate_user!
  before_action :ensure_super_admin
  before_action :set_admin, only: [:show, :edit, :update, :suspend, :activate]
  
  def index
    @admins = Admin.includes(:department).order(:full_name)
    
    # Filter by department
    if params[:department_id].present?
      @admins = @admins.where(department_id: params[:department_id])
    end
    
    # Filter by role
    if params[:role].present?
      @admins = @admins.where(role: params[:role])
    end
    
    # Search
    if params[:search].present?
      @admins = @admins.where(
        "full_name ILIKE ? OR email ILIKE ?",
        "%#{params[:search]}%", "%#{params[:search]}%"
      )
    end
    
    # Use Kaminari instead of pagy
    @admins = @admins.page(params[:page]).per(20)
  end
  
  def show
  end
  
  def new
    @admin = Admin.new
    # Pre-select department if passed in params
    @admin.department_id = params[:department_id] if params[:department_id].present?
  end
  
  def create
  @admin = Admin.new(admin_params)
  @admin.password = SecureRandom.hex(8) # Generate random password
  
  if @admin.save
    # TODO: Send email with password reset link
    if params[:return_to_department].present?
      redirect_to admin_department_path(@admin.department), notice: 'Admin user created successfully.'
    else
      redirect_to admin_admin_path(@admin), notice: 'Admin user created successfully. Password reset email sent.'
    end
  else
    render :new, status: :unprocessable_entity
  end
end
  
  def edit
  end
  
  def update
    if @admin.update(admin_params)
      redirect_to admin_admin_path(@admin), notice: 'Admin user updated successfully.'
    else
      render :edit, status: :unprocessable_entity
    end
  end
  
  def suspend
    if @admin.update(status: :suspended)
      redirect_to admin_admin_path(@admin), notice: 'Admin user suspended.'
    else
      redirect_to admin_admin_path(@admin), alert: 'Failed to suspend admin user.'
    end
  end
  
  def activate
    if @admin.update(status: :active)
      redirect_to admin_admin_path(@admin), notice: 'Admin user activated.'
    else
      redirect_to admin_admin_path(@admin), alert: 'Failed to activate admin user.'
    end
  end

  def role_options
    department = Department.find(params[:department_id])
    @role_options = role_options_for_department(department)
    
    render partial: 'role_select', locals: { role_options: @role_options }
  end
  
  private
  

  def role_options_for_department(department)
    return [] unless department
    
    if department.code == 'LABOUR'
      # Labour department gets all labour-specific roles
      [
        ['Labour Admin', 'labour_admin'],
        ['Labour Editor', 'labour_editor'],
        ['Labour Viewer', 'labour_viewer']
      ]
    else
      # Other departments only get department head and officer
      [
        ['Department Head', 'department_head'],
        ['Department Officer', 'department_officer']
      ]
    end
  end
  
  def ensure_admin_for_role_options
    unless current_user.is_a?(Admin)
      head :forbidden
    end
  end
  
  def set_admin
    @admin = Admin.find(params[:id])
  end
  
  def admin_params
    params.require(:admin).permit(
      :email, :full_name, :department_id, :role, :status
    )
  end
  
  def ensure_super_admin
    unless current_user.is_a?(Admin) && (current_user.role_super_admin? || current_user.role_labour_admin?)
      redirect_to root_path, alert: "Access denied. Super admin only."
    end
  end
end