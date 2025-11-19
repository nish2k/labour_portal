# app/controllers/admin/department/work_permit_approvals_controller.rb
class Admin::Department::WorkPermitApprovalsController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_department_admin
  before_action :set_work_permit_approval, only: [:show, :approve, :reject]
  
  def index
    department = current_user.dept
    
    @work_permit_approvals = WorkPermitApproval
      .includes(work_permit: :applicant)
      .where(department: department)
      .order(created_at: :desc)
    
    # Filter by status if provided
    if params[:status].present?
      @work_permit_approvals = @work_permit_approvals.where(status: params[:status])
    end
    
    @work_permit_approvals = @work_permit_approvals.page(params[:page]).per(20)
    
    # Statistics
    @stats = {
      total: WorkPermitApproval.where(department: department).count,
      pending: WorkPermitApproval.where(department: department, status: :pending).count,
      approved: WorkPermitApproval.where(department: department, status: :approved).count,
      rejected: WorkPermitApproval.where(department: department, status: :rejected).count
    }
  end
  
  def show
    @work_permit = @work_permit_approval.work_permit
  end
  
  def approve
    unless @work_permit_approval.can_approve?(current_user)
      redirect_to admin_department_work_permit_approval_path(@work_permit_approval), 
                  alert: 'Cannot approve this application.'
      return
    end
    
    begin
      result = @work_permit_approval.approve!(current_user, params[:notes])
      
      if result
        redirect_to admin_department_work_permit_approval_path(@work_permit_approval), 
                    notice: 'Work permit application approved for your department.'
      else
        redirect_to admin_department_work_permit_approval_path(@work_permit_approval), 
                    alert: 'Failed to approve application.'
      end
    rescue => e
      redirect_to admin_department_work_permit_approval_path(@work_permit_approval), 
                  alert: "Failed to approve application: #{e.message}"
    end
  end
  
  def reject
    unless @work_permit_approval.can_reject?(current_user)
      redirect_to admin_department_work_permit_approval_path(@work_permit_approval), 
                  alert: 'Cannot reject this application.'
      return
    end
    
    reason = params[:rejection_reason]
    if reason.blank?
      redirect_to admin_department_work_permit_approval_path(@work_permit_approval), 
                  alert: 'Please provide a rejection reason.'
      return
    end
    
    begin
      result = @work_permit_approval.reject!(current_user, reason)
      
      if result
        redirect_to admin_department_work_permit_approval_path(@work_permit_approval), 
                    notice: 'Work permit application rejected.'
      else
        redirect_to admin_department_work_permit_approval_path(@work_permit_approval), 
                    alert: 'Failed to reject application.'
      end
    rescue => e
      redirect_to admin_department_work_permit_approval_path(@work_permit_approval), 
                  alert: "Failed to reject application: #{e.message}"
    end
  end
  
  private
  
  def set_work_permit_approval
    @work_permit_approval = WorkPermitApproval.find(params[:id])
  end
  
  def ensure_department_admin
    unless current_user.is_a?(Admin) && current_user.dept.present?
      redirect_to root_path, alert: 'Access denied. Department admin access required.'
    end
  end
end