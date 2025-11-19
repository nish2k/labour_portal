# app/helpers/work_permits_helper.rb
module WorkPermitsHelper
  # ============================================================================
  # AUTHORIZATION HELPERS
  # ============================================================================
  
  def can_create_work_permit?(user)
    return false unless user
    
    case user
    when Employer
      user.can_create_new_work_permit?
    when SelfEmployed
      user.can_create_new_work_permit?
    else
      false
    end
  end
  
  def work_permit_creation_message(user)
    return nil unless user.is_a?(SelfEmployed)
    
    if user.has_active_work_permit?
      "You already have an active work permit application. Self-employed applicants can only have one work permit at a time."
    elsif !user.approval_approved?
      "Your account must be approved before you can submit a work permit application."
    end
  end

  # ============================================================================
  # STATUS & BADGE HELPERS
  # ============================================================================
  
  # Returns the appropriate badge CSS class based on work permit status
    def status_badge_class
    case status
    when 'draft' then 'bg-secondary-lt'
    when 'submitted' then 'bg-info-lt'
    when 'under_review' then 'bg-cyan-lt'
    when 'pending_department_approvals' then 'bg-yellow-lt'
    when 'all_departments_approved' then 'bg-lime-lt'
    when 'pending_minister_approval' then 'bg-purple-lt'
    when 'approved' then 'bg-green-lt'
    when 'rejected' then 'bg-red-lt'
    when 'withdrawn' then 'bg-orange-lt'
    else 'bg-secondary-lt'
    end
  end


  # Status icon (for timeline, etc.)
  def status_icon(status)
    case status.to_s
    when 'draft'
      '<span class="status-dot status-dot-animated bg-secondary-lt"></span>'.html_safe
    when 'submitted', 'under_review'
      '<span class="status-dot status-dot-animated bg-blue-lt"></span>'.html_safe
    when 'approved'
      '<span class="status-dot status-dot-animated bg-green-lt"></span>'.html_safe
    when 'rejected'
      '<span class="status-dot status-dot-animated bg-red-lt"></span>'.html_safe
    when 'withdrawn'
      '<span class="status-dot status-dot-animated bg-yellow-lt"></span>'.html_safe
    else
      '<span class="status-dot bg-secondary-lt"></span>'.html_safe
    end
  end

  # ============================================================================
  # PERMIT TYPE HELPERS
  # ============================================================================
  
  # Returns the appropriate icon for permit type
  def permit_type_icon(permit_type)
    case permit_type.to_s
    when 'initial'
      '<svg xmlns="http://www.w3.org/2000/svg" class="icon" width="24" height="24" viewBox="0 0 24 24" stroke-width="2" stroke="currentColor" fill="none" stroke-linecap="round" stroke-linejoin="round"><path stroke="none" d="M0 0h24v24H0z" fill="none"/><path d="M14 3v4a1 1 0 0 0 1 1h4" /><path d="M17 21h-10a2 2 0 0 1 -2 -2v-14a2 2 0 0 1 2 -2h7l5 5v11a2 2 0 0 1 -2 2z" /><path d="M12 11l0 6" /><path d="M9 14l6 0" /></svg>'.html_safe
    when 'renewal'
      '<svg xmlns="http://www.w3.org/2000/svg" class="icon" width="24" height="24" viewBox="0 0 24 24" stroke-width="2" stroke="currentColor" fill="none" stroke-linecap="round" stroke-linejoin="round"><path stroke="none" d="M0 0h24v24H0z" fill="none"/><path d="M20 11a8.1 8.1 0 0 0 -15.5 -2m-.5 -4v4h4" /><path d="M4 13a8.1 8.1 0 0 0 15.5 2m.5 4v-4h-4" /></svg>'.html_safe
    when 'replacement'
      '<svg xmlns="http://www.w3.org/2000/svg" class="icon" width="24" height="24" viewBox="0 0 24 24" stroke-width="2" stroke="currentColor" fill="none" stroke-linecap="round" stroke-linejoin="round"><path stroke="none" d="M0 0h24v24H0z" fill="none"/><path d="M8 7a4 4 0 1 0 8 0a4 4 0 0 0 -8 0" /><path d="M6 21v-2a4 4 0 0 1 4 -4h3.5" /><path d="M22 22l-5 -5" /><path d="M17 22l5 -5" /></svg>'.html_safe
    else
      '<svg xmlns="http://www.w3.org/2000/svg" class="icon" width="24" height="24" viewBox="0 0 24 24" stroke-width="2" stroke="currentColor" fill="none" stroke-linecap="round" stroke-linejoin="round"><path stroke="none" d="M0 0h24v24H0z" fill="none"/><path d="M14 3v4a1 1 0 0 0 1 1h4" /><path d="M17 21h-10a2 2 0 0 1 -2 -2v-14a2 2 0 0 1 2 -2h7l5 5v11a2 2 0 0 1 -2 2z" /></svg>'.html_safe
    end
  end

  # ============================================================================
  # DATE & EXPIRY HELPERS
  # ============================================================================
  
  # Format employment dates in a readable way
  def employment_period(work_permit)
    if work_permit.employment_start_date && work_permit.employment_end_date
      "#{work_permit.employment_start_date.strftime('%b %d, %Y')} - #{work_permit.employment_end_date.strftime('%b %d, %Y')}"
    elsif work_permit.employment_start_date
      "From #{work_permit.employment_start_date.strftime('%b %d, %Y')}"
    else
      "Not specified"
    end
  end

  # Calculate days until expiry
  def days_until_expiry(work_permit)
    return nil unless work_permit.expires_at
    (work_permit.expires_at.to_date - Date.today).to_i
  end

  # Returns expiry badge with appropriate styling
  def expiry_badge(work_permit)
    days = days_until_expiry(work_permit)
    return nil unless days

    if days < 0
      content_tag(:span, "Expired #{days.abs} days ago", class: 'badge bg-red-lt')
    elsif days < 30
      content_tag(:span, "Expires in #{days} days", class: 'badge bg-warning-lt')
    elsif days < 90
      content_tag(:span, "Expires in #{days} days", class: 'badge bg-info-lt')
    else
      content_tag(:span, "Expires in #{days} days", class: 'badge bg-green-lt')
    end
  end

  # Check if permit is expiring soon (within 90 days)
  def expiring_soon?(work_permit)
    days = days_until_expiry(work_permit)
    days && days > 0 && days <= 90
  end

  # ============================================================================
  # FORMATTING HELPERS
  # ============================================================================
  
  # Format currency (XCD)
  def format_xcd(amount)
    number_to_currency(amount, unit: "EC$", precision: 2)
  end

  # Returns human-readable applicant type
  def applicant_type_label(applicant)
    case applicant
    when Employer
      content_tag(:span, 'Employer', class: 'badge bg-blue-lt')
    when SelfEmployed
      content_tag(:span, 'Self-Employed', class: 'badge bg-purple-lt')
    else
      content_tag(:span, 'Unknown', class: 'badge bg-secondary-lt')
    end
  end

  # ============================================================================
  # PERMISSION HELPERS
  # ============================================================================
  
  # Check if user can perform actions on this permit
  def can_manage_permit?(work_permit)
    current_user.admin? || 
    (work_permit.applicant == current_user && work_permit.can_edit?)
  end

  # ============================================================================
  # DOCUMENT HELPERS
  # ============================================================================
  
  # Format document file size
  def document_size(document)
    number_to_human_size(document.byte_size)
  end

  # Get document icon based on content type
  def document_icon(document)
    case document.content_type
    when /pdf/
      '<svg xmlns="http://www.w3.org/2000/svg" class="icon text-red" width="24" height="24" viewBox="0 0 24 24" stroke-width="2" stroke="currentColor" fill="none" stroke-linecap="round" stroke-linejoin="round"><path stroke="none" d="M0 0h24v24H0z" fill="none"/><path d="M14 3v4a1 1 0 0 0 1 1h4" /><path d="M17 21h-10a2 2 0 0 1 -2 -2v-14a2 2 0 0 1 2 -2h7l5 5v11a2 2 0 0 1 -2 2z" /><path d="M9 17h6" /><path d="M9 13h6" /></svg>'.html_safe
    when /image/
      '<svg xmlns="http://www.w3.org/2000/svg" class="icon text-blue" width="24" height="24" viewBox="0 0 24 24" stroke-width="2" stroke="currentColor" fill="none" stroke-linecap="round" stroke-linejoin="round"><path stroke="none" d="M0 0h24v24H0z" fill="none"/><path d="M15 8h.01" /><path d="M3 6a3 3 0 0 1 3 -3h12a3 3 0 0 1 3 3v12a3 3 0 0 1 -3 3h-12a3 3 0 0 1 -3 -3v-12z" /><path d="M3 16l5 -5c.928 -.893 2.072 -.893 3 0l5 5" /><path d="M14 14l1 -1c.928 -.893 2.072 -.893 3 0l3 3" /></svg>'.html_safe
    when /word|msword|document/
      '<svg xmlns="http://www.w3.org/2000/svg" class="icon text-primary" width="24" height="24" viewBox="0 0 24 24" stroke-width="2" stroke="currentColor" fill="none" stroke-linecap="round" stroke-linejoin="round"><path stroke="none" d="M0 0h24v24H0z" fill="none"/><path d="M14 3v4a1 1 0 0 0 1 1h4" /><path d="M17 21h-10a2 2 0 0 1 -2 -2v-14a2 2 0 0 1 2 -2h7l5 5v11a2 2 0 0 1 -2 2z" /></svg>'.html_safe
    else
      '<svg xmlns="http://www.w3.org/2000/svg" class="icon text-muted" width="24" height="24" viewBox="0 0 24 24" stroke-width="2" stroke="currentColor" fill="none" stroke-linecap="round" stroke-linejoin="round"><path stroke="none" d="M0 0h24v24H0z" fill="none"/><path d="M14 3v4a1 1 0 0 0 1 1h4" /><path d="M17 21h-10a2 2 0 0 1 -2 -2v-14a2 2 0 0 1 2 -2h7l5 5v11a2 2 0 0 1 -2 2z" /></svg>'.html_safe
    end
  end

  # ============================================================================
  # VERIFICATION HELPERS
  # ============================================================================
  
  # Generate verification QR code (if you implement this feature)
  def verification_qr_code(work_permit)
    # Placeholder for QR code generation
    # You can use a gem like 'rqrcode' or 'rqrcode_png'
    # For now, just return a verification link
    return nil unless work_permit.verification_code.present?
    
    verification_url = verify_work_permit_url(code: work_permit.verification_code)
    link_to verification_url, verification_url, target: '_blank', class: 'text-muted'
  end
end