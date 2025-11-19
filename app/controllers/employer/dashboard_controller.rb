# app/controllers/employer/dashboard_controller.rb
class Employer::DashboardController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_employer
  before_action :ensure_approved
  
  def index
    @employer = current_user
    
    @stats = {
      total_work_permits: @employer.work_permits.count,
      active_work_permits: @employer.work_permits.status_approved.count,
      pending_work_permits: @employer.work_permits.active_applications.count,
      approved_work_permits: @employer.work_permits.status_approved.count,
      draft_work_permits: @employer.work_permits.status_draft.count
    }
    
    @recent_work_permits = @employer.work_permits.recent.limit(5)
  end
  
  private
  
  def ensure_employer
    unless current_user.is_a?(Employer)
      redirect_to dashboard_path, alert: "Access denied."
    end
  end
  
  def ensure_approved
    unless current_user.approval_approved?
      redirect_to dashboard_path
    end
  end
end