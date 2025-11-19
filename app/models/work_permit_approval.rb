# app/models/work_permit_approval.rb
class WorkPermitApproval < ApplicationRecord
  # Associations
  belongs_to :work_permit
  belongs_to :department
  belongs_to :approved_by, class_name: 'Admin', optional: true
  belongs_to :rejected_by, class_name: 'Admin', optional: true
  
  # Validations
  validates :department_id, uniqueness: { scope: :work_permit_id }
  validates :approval_order, presence: true, numericality: { greater_than: 0 }
  
  # Enums
  enum :status, {
    pending: 0,
    approved: 1,
    rejected: 2,
    not_required: 3
  }, prefix: :status
  
  # Scopes
  scope :pending, -> { where(status: :pending) }
  scope :approved, -> { where(status: :approved) }
  scope :rejected, -> { where(status: :rejected) }
  scope :completed, -> { where(status: [:approved, :rejected]) }
  scope :required, -> { where(required: true) }
  scope :in_order, -> { order(:approval_order) }
  
  # Methods
  def can_approve?(admin)
    return false unless status_pending?
    return false unless admin.is_a?(Admin)
    return false unless work_permit.status_pending_department_approvals?
    
    # Super admin can approve for any department
    return true if admin.role_super_admin?
    
    # Admin must be from this department and have approval rights
    admin.department == department && admin.can_approve_work_permits?
  end
  
  def can_reject?(admin)
    return false unless status_pending?
    return false unless admin.is_a?(Admin)
    return false unless work_permit.status_pending_department_approvals?
    
    # Super admin can reject for any department
    return true if admin.role_super_admin?
    
    # Admin must be from this department and have approval rights
    admin.department == department && admin.can_approve_work_permits?
  end
  
  def approve!(admin, notes = nil)
    return false unless can_approve?(admin)
    
    transaction do
      update!(
        status: :approved,
        approved_by: admin,
        approved_at: Time.current,
        notes: notes
      )
      
      # Check if all departments have approved
      work_permit.check_all_departments_approved!
    end
  end
  
  def reject!(admin, reason)
    return false unless can_reject?(admin)
    return false if reason.blank?
    
    transaction do
      update!(
        status: :rejected,
        rejected_by: admin,
        rejected_at: Time.current,
        rejection_reason: reason
      )
      
      # Auto-reject the entire work permit when any department rejects
      work_permit.reject!(admin, "Rejected by #{department.name}: #{reason}")
    end
  end
  
  def status_badge_class
    case status
    when 'pending' then 'bg-yellow'
    when 'approved' then 'bg-green'
    when 'rejected' then 'bg-red'
    when 'not_required' then 'bg-secondary'
    else 'bg-secondary'
    end
  end
  
  def department_name
    department&.name || 'Unknown Department'
  end
  
  def reviewed?
    status_approved? || status_rejected?
  end
  
  def reviewer_name
    if status_approved?
      approved_by&.full_name || 'Unknown'
    elsif status_rejected?
      rejected_by&.full_name || 'Unknown'
    else
      'N/A'
    end
  end
  
  def review_date
    approved_at || rejected_at
  end
end