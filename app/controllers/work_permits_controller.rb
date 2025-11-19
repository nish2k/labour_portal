# app/controllers/work_permits_controller.rb
class WorkPermitsController < ApplicationController
  # Skip authentication for public verification
  skip_before_action :authenticate_user!, only: [:verify]
  
  # Before actions for authenticated actions only
  before_action :authenticate_user!, except: [:verify]
  before_action :ensure_applicant, except: [:verify]
  before_action :ensure_approved, except: [:verify]
  before_action :set_work_permit, only: [:show, :edit, :update, :destroy, :submit, :withdraw]
  before_action :ensure_can_create, only: [:new, :create]
  
  # ========================================
  # PUBLIC ACTION (No authentication)
  # ========================================
  
  def verify
    @work_permit = WorkPermit.find_by(permit_number: params[:permit_number])
    
    if @work_permit.nil?
      @status = :not_found
      @message = "Work permit not found"
    elsif @work_permit.active_permit?
      @status = :valid
      @message = "Valid work permit"
    elsif @work_permit.expired_permit?
      @status = :expired
      @message = "Work permit expired"
    elsif @work_permit.status_approved? && !@work_permit.permit_issued?
      @status = :pending_issuance
      @message = "Work permit approved but not yet issued"
    else
      @status = :invalid
      @message = "Work permit not active"
    end
    
    respond_to do |format|
      format.html
      format.json { render json: verification_json }
    end
  end
  
  # ========================================
  # AUTHENTICATED ACTIONS (Employer/Self-Employed)
  # ========================================
  
  def index
    @work_permits = current_user.work_permits.recent
    
    # Apply filters if present
    if params[:status].present?
      @work_permits = @work_permits.where(status: params[:status])
    end
    
    if params[:permit_type].present?
      @work_permits = @work_permits.where(permit_type: params[:permit_type])
    end
    
    # Paginate with Kaminari
    @work_permits = @work_permits.page(params[:page]).per(20)
    
     @stats = {
      total: WorkPermit.count,
      submitted: WorkPermit.status_submitted.count,
      under_review: WorkPermit.status_under_review.count,
      pending_departments: WorkPermit.status_pending_department_approvals.count,
      awaiting_final: WorkPermit.where(status: [:all_departments_approved, :pending_minister_approval]).count,
      approved: WorkPermit.status_approved.count,
      rejected: WorkPermit.status_rejected.count,
      pending_collection: WorkPermit.pending_collection.count,
      collected: WorkPermit.collected.count
    }
    
  end
  
  def show
    # Load original permit for renewals/variations
    if @work_permit.type_renewal_variation? && @work_permit.original_permit
      @original_permit = @work_permit.original_permit
    end
  end
  
  def select_type
    # Show permit type selection page
  end
  
  def select_permit_for_renewal
    # Show list of permits that can be renewed OR varied
    @eligible_permits = current_user.work_permits
                                    .renewable_or_variable
                                    .order(expires_at: :desc)
    
    if @eligible_permits.none?
      redirect_to work_permits_path, 
                  alert: 'No permits available for renewal or variation at this time. You must have an approved permit.'
    end
  end
  
  def new
    permit_type = params[:permit_type]
    
    # Redirect to type selection if no type specified
    unless permit_type.present?
      redirect_to select_type_work_permits_path and return
    end
    
    # For renewals/variations, redirect to permit selection if no permit specified
    if permit_type == 'renewal_variation' && params[:original_permit_id].blank?
      redirect_to select_permit_for_renewal_work_permits_path and return
    end
    
    @work_permit = current_user.work_permits.build
    @work_permit.permit_type = permit_type
    
    # Set defaults - all permits are 1 year
    @work_permit.salary_period = :monthly
    @work_permit.duration_unit = :years
    @work_permit.employment_duration = 1
    @work_permit.salary_currency = 'XCD'
    
    # Handle renewal/variation
    if @work_permit.type_renewal_variation? && params[:original_permit_id].present?
      @original_permit = current_user.work_permits.find(params[:original_permit_id])
      @work_permit.original_permit = @original_permit
      @work_permit.copy_from_original_permit!
      @work_permit.renewal_type = 'renewal_only' # Default to renewal only
    end
    
    # Set default start date for first-time applications
    if @work_permit.type_first_time?
      @work_permit.requested_start_date = Date.today
    end
    
    # Set default start date for exemptions
    if @work_permit.type_exemption?
      @work_permit.requested_start_date = Date.today
    end
  end
  
  def create
    @work_permit = current_user.work_permits.build(work_permit_params)
    
    # For renewal/variation, detect changes
    if @work_permit.type_renewal_variation?
      @work_permit.detect_changes!
    end
    
    if @work_permit.save
      message = "Work permit application created successfully."
      
      if @work_permit.type_renewal_variation?
        if @work_permit.has_variations?
          changed = @work_permit.changed_fields.map { |f| f.humanize }.join(', ')
          message += " Changes detected: #{changed}."
        else
          message += " This is a renewal with no changes."
        end
      end
      
      message += " Please upload required documents and submit."
      
      redirect_to work_permit_path(@work_permit), notice: message
    else
      # Reload data for re-rendering form
      if @work_permit.type_renewal_variation? && @work_permit.original_permit
        @original_permit = @work_permit.original_permit
      end
      render :new, status: :unprocessable_entity
    end
  end
  
  def edit
    unless @work_permit.status_draft?
      redirect_to work_permit_path(@work_permit), 
                  alert: 'Only draft applications can be edited.'
      return
    end
    
    # Load original permit for renewals
    if @work_permit.type_renewal_variation? && @work_permit.original_permit
      @original_permit = @work_permit.original_permit
    end
  end
  
  def update
    unless @work_permit.status_draft?
      redirect_to work_permit_path(@work_permit), 
                  alert: 'Only draft applications can be edited.'
      return
    end
    
    # Store old values for renewal/variation change detection
    old_attributes = @work_permit.attributes.dup if @work_permit.type_renewal_variation?
    
    if @work_permit.update(work_permit_params)
      # For renewal/variation, detect changes after update
      if @work_permit.type_renewal_variation?
        @work_permit.detect_changes!
        @work_permit.save # Save the detected changes
      end
      
      redirect_to work_permit_path(@work_permit), 
                  notice: 'Work permit application updated successfully.'
    else
      # Reload data for re-rendering form
      if @work_permit.type_renewal_variation? && @work_permit.original_permit
        @original_permit = @work_permit.original_permit
      end
      render :edit, status: :unprocessable_entity
    end
  end
  
  def destroy
    unless @work_permit.status_draft?
      redirect_to work_permits_path, 
                  alert: 'Only draft applications can be deleted.'
      return
    end
    
    @work_permit.destroy
    redirect_to work_permits_path, 
                notice: 'Draft application deleted successfully.'
  end
  
  def submit
    unless @work_permit.can_submit?
      # Provide specific feedback
      reasons = []
      reasons << "Application is not in draft status" unless @work_permit.status_draft?
      reasons << "Application has validation errors" unless @work_permit.valid?
      reasons << "Missing required documents: #{@work_permit.missing_documents.join(', ')}" if @work_permit.missing_documents.any?
      reasons << "Your account must be approved" unless current_user.approval_approved?
      
      redirect_to work_permit_path(@work_permit), 
                  alert: "Cannot submit application. #{reasons.join('. ')}"
      return
    end
    
    if @work_permit.submit!
      redirect_to work_permit_path(@work_permit), 
                  notice: 'Work permit application submitted successfully! You will be notified once it has been reviewed.'
    else
      redirect_to work_permit_path(@work_permit), 
                  alert: 'Failed to submit application. Please try again.'
    end
  end
  
  def withdraw
    unless @work_permit.can_withdraw?
      redirect_to work_permit_path(@work_permit), 
                  alert: 'This application cannot be withdrawn at this stage.'
      return
    end
    
    if @work_permit.withdraw!
      redirect_to work_permit_path(@work_permit), 
                  notice: 'Work permit application has been withdrawn.'
    else
      redirect_to work_permit_path(@work_permit), 
                  alert: 'Failed to withdraw application.'
    end
  end
  
  private
  
  # ========================================
  # PRIVATE METHODS - Verification (Public)
  # ========================================
  
  def verification_json
    {
      status: @status,
      message: @message,
      work_permit: @work_permit ? {
        permit_number: @work_permit.permit_number,
        holder_name: @work_permit.worker_full_name,
        occupation: @work_permit.job_title,
        employer: @work_permit.applicant_name,
        issued_at: @work_permit.issued_at,
        expires_at: @work_permit.expires_at
      } : nil
    }
  end
  
  # ========================================
  # PRIVATE METHODS - Authenticated Actions
  # ========================================
  
  def set_work_permit
    # Security: Scope to current user's permits only
    @work_permit = current_user.work_permits.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    redirect_to work_permits_path, alert: 'Work permit not found.'
  end
  
  def work_permit_params
    # Base params that everyone can set
    base_params = [
      # Permit type and related fields
      :permit_type,
      :original_permit_id,
      :renewal_type,
      :variation_reason,
      :variation_effective_date,
      :exemption_category,
      :exemption_reason,
      :exemption_justification,
      :investment_amount,
      :investment_description,
      :key_personnel_role,
      :technical_expertise,
      :requested_start_date,
      :requested_end_date,
      
      # Worker fields
      :worker_first_name, 
      :worker_last_name, 
      :worker_middle_name,
      :worker_nationality, 
      :worker_passport_number, 
      :worker_date_of_birth,
      :worker_email, 
      :worker_phone, 
      :worker_current_address, 
      :worker_gender,
      
      # Job fields
      :job_title, 
      :job_description,
      :proposed_salary, 
      :salary_currency, 
      :salary_period,
      :employment_start_date, 
      :employment_duration, 
      :duration_unit,
      :workplace_address,
      :special_skills_required,
      
      # Common application details
      :reason_for_hire,
      
      # Legacy fields (for backward compatibility)
      :is_renewal, 
      :previous_permit_number
    ]
    
    # Add employer-specific params
    if current_user.is_a?(Employer)
      base_params += [
        :local_recruitment_efforts
      ]
    end
    
    # Add self-employed-specific params
    if current_user.is_a?(SelfEmployed)
      base_params += [
        :business_plan, 
        :projected_income
      ]
    end
    
    params.require(:work_permit).permit(*base_params)
  end
  
  def ensure_applicant
    unless current_user.is_a?(Employer) || current_user.is_a?(SelfEmployed)
      redirect_to root_path, alert: 'Access denied.'
    end
  end
  
  def ensure_approved
    unless current_user.approval_approved?
      redirect_to applicant_dashboard_path, 
                  alert: 'Your account must be approved before you can manage work permits.'
    end
  end
  
  def ensure_can_create
    # Check if trying to create renewal/variation but no permits available
    if params[:permit_type] == 'renewal_variation'
      unless current_user.work_permits.renewable_or_variable.exists?
        redirect_to work_permits_path, 
                    alert: 'No permits available for renewal or variation at this time. You must have an approved permit.'
        return
      end
    end
    
    # For self-employed, check if they already have an active application (first-time only)
    if current_user.is_a?(SelfEmployed) && params[:permit_type] == 'first_time'
      unless current_user.can_create_new_work_permit?
        redirect_to work_permits_path, 
                    alert: 'You already have an active work permit application. Self-employed can only have one application at a time.'
        return
      end
    end
    
    # Employers can have multiple permits, so no restriction for them
  end
end