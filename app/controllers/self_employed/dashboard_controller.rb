# app/controllers/self_employed/dashboard_controller.rb
class SelfEmployed::DashboardController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_self_employed
  before_action :ensure_approved
  
  def index
    @self_employed = current_user
    
    @stats = {
      total_work_permits: @self_employed.work_permits.count,
      draft_work_permits: @self_employed.work_permits.status_draft.count,
      pending_work_permits: @self_employed.work_permits.active_applications.count,
      approved_work_permits: @self_employed.work_permits.status_approved.count
    }
    
    @active_permit = @self_employed.active_work_permit
  end
  
  private
  
  def ensure_self_employed
    unless current_user.is_a?(SelfEmployed)
      redirect_to root_path, alert: "Access denied."
    end
  end
  
  def ensure_approved
    return if current_user.approval_approved?
    
    # Redirect to a "pending approval" page with a message
    redirect_to root_path, notice: "Your account is pending approval. You'll receive an email once approved by the Labour Department."
  end
end