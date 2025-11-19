# app/controllers/dashboard_controller.rb
class DashboardController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_applicant
  
  def index
    @user = current_user
    
    # Set display names based on user type
    if @user.is_a?(Employer)
      @company_name = @user.company_name
      @can_create_multiple = true
    elsif @user.is_a?(SelfEmployed)
      @business_name = @user.full_name
      @can_create_multiple = false
      @can_create_new = @user.can_create_new_work_permit?
    end
    
    # Check approval status
    if @user.approval_pending?
      @pending_approval = true
      render 'dashboard/pending_approval' and return
    elsif @user.approval_rejected?
      @rejection_reason = @user.rejection_reason
      render 'dashboard/rejected' and return
    elsif @user.approval_suspended?
      @suspension_reason = @user.suspension_reason
      render 'dashboard/suspended' and return
    end
    
    # User is approved - show full dashboard
    calculate_stats
    load_recent_permits
    
    render 'dashboard/index'
  end
  
  private
  
  def ensure_applicant
    if current_user.is_a?(Admin)
      redirect_to admin_dashboard_path and return
    end
    
    unless current_user.is_a?(Employer) || current_user.is_a?(SelfEmployed)
      redirect_to root_path, alert: 'Access denied. This area is for employers and self-employed applicants only.'
    end
  end
  
  def calculate_stats
    @stats = {
      total_work_permits: @user.work_permits.count,
      active_work_permits: @user.work_permits.status_approved.count,
      pending_work_permits: @user.work_permits.active_applications.count,
      approved_work_permits: @user.work_permits.status_approved.count,
      draft_work_permits: @user.work_permits.status_draft.count,
      expiring_soon: @user.work_permits.expiring_soon.count
    }
  end
  
  def load_recent_permits
    @recent_work_permits = @user.work_permits.recent.limit(5)
  end
end