# app/controllers/self_employed/work_permits_controller.rb
class SelfEmployed::WorkPermitsController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_self_employed
  before_action :ensure_approved
  before_action :set_work_permit, only: [:show, :edit, :update, :submit, :withdraw]
  before_action :ensure_can_create, only: [:new, :create]
  
  def index
    @work_permits = current_user.work_permits.recent
    
    # Apply filters if present
    if params[:status].present?
      @work_permits = @work_permits.where(status: params[:status])
    end
    
    if params[:permit_type].present?
      @work_permits = @work_permits.where(permit_type: params[:permit_type])
    end
    
    # Paginate
    @pagy, @work_permits = pagy(@work_permits, items: 20)
    
    @stats = {
      total: current_user.work_permits.count,
      draft: current_user.work_permits.status_draft.count,
      pending: current_user.work_permits.active_applications.count,
      approved: current_user.work_permits.status_approved.count,
      rejected: current_user.work_permits.status_rejected.count,
      expiring_soon: current_user.work_permits.expiring_soon.count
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
    # Show list of permits that can be renewed
    @eligible_permits = current_user.work_permits
                                    .renewable
                                    .order(expires_at: :desc)
    
    if @eligible_permits.none?
      redirect_to self_employed_work_permits_path, 
                  alert: 'No permits available for renewal at this time. Permits can be renewed up to 6 months before expiry.'
    end
  end
  
  def new
    permit_type = params[:permit_type]
    
    # Redirect to type selection if no type specified
    unless permit_type.present?
      redirect_to select_type_self_employed_work_permits_path and return
    end
    
    # For renewals, redirect to permit selection if no permit specified
    if permit_type == 'renewal_variation' && params[:original_permit_id].blank?
      redirect_to select_permit_for_renewal_self_employed_work_permits_path and return
    end
    
    # Check if self-employed already has a non-completed permit (only for first-time)
    if permit_type == 'first_time' && current_user.has_active_work_permit?
      redirect_to self_employed_work_permit_path(current_user.active_work_permit), 
                  alert: 'You already have an active work permit application. Self-employed can only have one application at a time.'
      return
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
      
      redirect_to self_employed_work_permit_path(@work_permit), notice: message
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
      redirect_to self_employed_work_permit_path(@work_permit), 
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
      redirect_to self_employed_work_permit_path(@work_permit), 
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
      
      redirect_to self_employed_work_permit_path(@work_permit), 
                  notice: 'Work permit application updated successfully.'
    else
      # Reload data for re-rendering form
      if @work_permit.type_renewal_variation? && @work_permit.original_permit
        @original_permit = @work_permit.original_permit
      end
      render :edit, status: :unprocessable_entity
    end
  end
  
  def submit
    unless @work_permit.can_submit?
      # Provide specific feedback
      reasons = []
      reasons << "Application is not in draft status" unless @work_permit.status_draft?
      reasons << "Application has validation errors" unless @work_permit.valid?
      reasons << "Missing required documents: #{@work_permit.missing_documents.join(', ')}" if @work_permit.missing_documents.any?
      reasons << "Your account must be approved" unless current_user.approval_approved?
      
      redirect_to self_employed_work_permit_path(@work_permit), 
                  alert: "Cannot submit application. #{reasons.join('. ')}"
      return
    end
    
    if @work_permit.submit!
      redirect_to self_employed_work_permit_path(@work_permit), 
                  notice: 'Work permit application submitted successfully! You will be notified once it has been reviewed.'
    else
      redirect_to self_employed_work_permit_path(@work_permit), 
                  alert: 'Failed to submit application. Please try again.'
    end
  end
  
  def withdraw
    unless @work_permit.can_withdraw?
      redirect_to self_employed_work_permit_path(@work_permit), 
                  alert: 'This application cannot be withdrawn at this stage.'
      return
    end
    
    if @work_permit.withdraw!
      redirect_to self_employed_work_permit_path(@work_permit), 
                  notice: 'Work permit application has been withdrawn.'
    else
      redirect_to self_employed_work_permit_path(@work_permit), 
                  alert: 'Failed to withdraw application.'
    end
  end
  
  private
  
  def set_work_permit
    @work_permit = current_user.work_permits.find(params[:id])
  end
  
  def work_permit_params
    params.require(:work_permit).permit(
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
      
      # Application details
      :reason_for_hire, 
      :special_skills_required,
      :business_plan, 
      :projected_income,
      
      # Legacy fields (for backward compatibility)
      :is_renewal, 
      :previous_permit_number
    )
  end
  
  def ensure_self_employed
    unless current_user.is_a?(SelfEmployed)
      redirect_to root_path, alert: 'Access denied.'
    end
  end
  
  def ensure_approved
    unless current_user.approval_approved?
      redirect_to self_employed_root_path, 
                  alert: 'Your account must be approved before you can manage work permits.'
    end
  end
  
  def ensure_can_create
    # For first-time applications, check if already has active permit
    if params[:permit_type] == 'first_time'
      if current_user.has_active_work_permit?
        redirect_to self_employed_work_permit_path(current_user.active_work_permit), 
                    alert: 'You already have an active work permit application. Self-employed can only have one application at a time.'
        return
      end
    end
    
    # For renewals, check if has renewable permits
    if params[:permit_type] == 'renewal_variation'
      unless current_user.work_permits.renewable.exists?
        redirect_to self_employed_work_permits_path, 
                    alert: 'No permits available for renewal at this time. Permits can be renewed up to 6 months before expiry.'
        return
      end
    end
    
    # Additional checks can be added here for exemptions if needed
  end
end