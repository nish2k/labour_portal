# app/controllers/admin/work_permits_controller.rb
class Admin::WorkPermitsController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_admin
  before_action :redirect_department_admins_to_their_queue, only: [:index]
  before_action :set_work_permit, only: [:show, :move_to_review, :send_to_departments, :give_final_approval, :reject, :card, :mark_collected]
  before_action :redirect_department_admins, only: [:show]
  
  def index
    @work_permits = WorkPermit.includes(:applicant, :work_permit_approvals)
                               .order(created_at: :desc)
    
    if params[:status].present?
      @work_permits = @work_permits.where(status: params[:status])
    end
    
    if params[:applicant_type].present?
      @work_permits = @work_permits.where(applicant_type: params[:applicant_type])
    end
    
    @work_permits = @work_permits.page(params[:page]).per(20)
    
    @stats = {
      total: WorkPermit.count,
      submitted: WorkPermit.status_submitted.count,
      under_review: WorkPermit.status_under_review.count,
      pending_departments: WorkPermit.status_pending_department_approvals.count,
      awaiting_final: WorkPermit.status_all_departments_approved.count,
      approved: WorkPermit.status_approved.count,
      rejected: WorkPermit.status_rejected.count,
      pending_collection: WorkPermit.pending_collection.count,
      collected: WorkPermit.collected.count
    }
  end
  
  def show
    @timeline_events = build_timeline_events
  end

  def card
  unless @work_permit.permit_issued?
    redirect_to admin_work_permit_path(@work_permit), alert: "Permit has not been issued yet"
    return
  end
  
  # No need to specify template, it will automatically look in admin/work_permits/
  render layout: 'print'
end
  
  def mark_collected
    unless @work_permit.permit_issued?
      redirect_to admin_work_permit_path(@work_permit), alert: "Permit has not been issued yet"
      return
    end
    
    if @work_permit.collected?
      redirect_to admin_work_permit_path(@work_permit), alert: "Permit has already been collected"
      return
    end
    
    collected_by_name = params[:collected_by_name]
    id_type = params[:id_type]
    id_number = params[:id_number]
    
    if collected_by_name.blank? || id_type.blank? || id_number.blank?
      redirect_to admin_work_permit_path(@work_permit), alert: "Please provide all collection details"
      return
    end
    
    if @work_permit.mark_as_collected!(
      admin: current_user,
      collected_by_name: collected_by_name,
      id_type: id_type,
      id_number: id_number
    )
      redirect_to admin_work_permit_path(@work_permit), notice: "Work permit marked as collected"
    else
      redirect_to admin_work_permit_path(@work_permit), alert: "Failed to mark permit as collected"
    end
  end
  
  def move_to_review
    unless @work_permit.can_move_to_under_review?(current_user)
      redirect_to admin_work_permit_path(@work_permit), alert: 'Cannot move this application to review.'
      return
    end
    
    if @work_permit.move_to_under_review!(current_user)
      redirect_to admin_work_permit_path(@work_permit), notice: 'Application moved to under review.'
    else
      redirect_to admin_work_permit_path(@work_permit), alert: 'Failed to move application to review.'
    end
  end
  
  def send_to_departments
    unless @work_permit.can_send_to_departments?(current_user)
      redirect_to admin_work_permit_path(@work_permit), alert: 'Cannot send this application to departments.'
      return
    end
    
    if @work_permit.send_to_departments!(current_user)
      redirect_to admin_work_permit_path(@work_permit), notice: 'Application sent to departments for approval.'
    else
      redirect_to admin_work_permit_path(@work_permit), alert: 'Failed to send application to departments.'
    end
  end
  
  def give_final_approval
    unless @work_permit.can_give_final_approval?(current_user)
      redirect_to admin_work_permit_path(@work_permit), alert: 'Cannot approve this application.'
      return
    end
    
    if @work_permit.give_final_approval!(current_user)
      flash[:success] = "Work permit approved and issued! Permit Number: #{@work_permit.permit_number}"
      redirect_to admin_work_permit_path(@work_permit)
    else
      redirect_to admin_work_permit_path(@work_permit), alert: 'Failed to approve work permit.'
    end
  end
  
  def reject
    unless @work_permit.can_reject?(current_user)
      redirect_to admin_work_permit_path(@work_permit), alert: 'Cannot reject this application.'
      return
    end
    
    reason = params[:rejection_reason]
    if reason.blank?
      redirect_to admin_work_permit_path(@work_permit), alert: 'Please provide a rejection reason.'
      return
    end
    
    if @work_permit.reject!(current_user, reason)
      redirect_to admin_work_permit_path(@work_permit), notice: 'Work permit application rejected.'
    else
      redirect_to admin_work_permit_path(@work_permit), alert: 'Failed to reject application.'
    end
  end
  
  private
  
  def set_work_permit
    @work_permit = WorkPermit.find(params[:id])
  end
  
  def ensure_admin
    unless current_user.is_a?(Admin)
      redirect_to root_path, alert: 'Access denied.'
    end
  end
  
  def redirect_department_admins_to_their_queue
    if current_user.is_department_admin? && !current_user.is_labour_staff?
      redirect_to admin_department_work_permit_approvals_path
    end
  end
  
  def redirect_department_admins
    if current_user.is_department_admin? && !current_user.is_labour_staff?
      approval = @work_permit.work_permit_approvals.find_by(department: current_user.department)
      
      if approval
        redirect_to admin_department_work_permit_approval_path(approval)
      else
        redirect_to admin_department_work_permit_approvals_path, alert: 'You do not have an approval task for this work permit.'
      end
    end
  end
  
  def build_timeline_events
    events = []
    
    events << {
      icon: 'file-plus',
      color: 'blue',
      title: 'Application Created',
      time: @work_permit.created_at,
      description: "By #{@work_permit.applicant_name}"
    }
    
    if @work_permit.submitted_at
      events << {
        icon: 'send',
        color: 'green',
        title: 'Application Submitted',
        time: @work_permit.submitted_at
      }
    end
    
    if @work_permit.under_review_at
      events << {
        icon: 'eye',
        color: 'cyan',
        title: 'Under Review',
        time: @work_permit.under_review_at,
        description: "By #{@work_permit.reviewed_by&.full_name}"
      }
    end
    
    if @work_permit.sent_to_departments_at
      events << {
        icon: 'share',
        color: 'yellow',
        title: 'Sent to Departments',
        time: @work_permit.sent_to_departments_at,
        description: "By #{@work_permit.sent_to_departments_by&.full_name}"
      }
    end
    
    @work_permit.work_permit_approvals.where.not(approved_at: nil).each do |approval|
      events << {
        icon: 'check',
        color: 'lime',
        title: "#{approval.department.name} Approved",
        time: approval.approved_at,
        description: "By #{approval.approved_by&.full_name}"
      }
    end
    
    @work_permit.work_permit_approvals.where.not(rejected_at: nil).each do |approval|
      events << {
        icon: 'x',
        color: 'red',
        title: "#{approval.department.name} Rejected",
        time: approval.rejected_at,
        description: "By #{approval.rejected_by&.full_name}"
      }
    end
    
    if @work_permit.all_departments_approved_at
      events << {
        icon: 'checks',
        color: 'lime',
        title: 'All Departments Approved',
        time: @work_permit.all_departments_approved_at
      }
    end
    
    if @work_permit.approved_at
      events << {
        icon: 'certificate',
        color: 'green',
        title: 'Work Permit Approved',
        time: @work_permit.approved_at,
        description: "By #{@work_permit.approved_by&.full_name}"
      }
    end
    
    if @work_permit.issued_at
      events << {
        icon: 'id-badge',
        color: 'green',
        title: 'Permit Issued',
        time: @work_permit.issued_at,
        description: "Permit Number: #{@work_permit.permit_number}"
      }
    end
    
    if @work_permit.collected_at
      events << {
        icon: 'user-check',
        color: 'teal',
        title: 'Permit Collected',
        time: @work_permit.collected_at,
        description: "Collected by #{@work_permit.collected_by_name} (#{@work_permit.collected_by_id_type}: #{@work_permit.collected_by_id_number})"
      }
    end
    
    if @work_permit.rejected_at
      events << {
        icon: 'ban',
        color: 'red',
        title: 'Application Rejected',
        time: @work_permit.rejected_at,
        description: "By #{@work_permit.rejected_by&.full_name}"
      }
    end
    
    if @work_permit.withdrawn_at
      events << {
        icon: 'x',
        color: 'orange',
        title: 'Application Withdrawn',
        time: @work_permit.withdrawn_at
      }
    end
    
    events.sort_by { |e| e[:time] }
  end
end