# app/models/employer.rb
class Employer < User
  # Associations
  has_many :work_permits, as: :applicant, dependent: :restrict_with_error

  
  # Validations
  validates :company_name, presence: true
  validates :phone, presence: true
  validates :registration_number, uniqueness: true, allow_blank: true
  validates :industry, presence: true, on: :update
  
  # Callbacks
  before_validation :set_default_approval_status, on: :create
  
  # Enums
  enum :approval_status, {
    pending: 0,
    approved: 1,
    rejected: 2,
    suspended: 3
  }, prefix: :approval
  
  # Scopes
  scope :approved, -> { where(approval_status: 1) }
  scope :pending, -> { where(approval_status: 0) }
  scope :recent, -> { order(created_at: :desc) }
  
  # Methods
  def can_submit_work_permit_applications?
    approval_approved? && active?
  end

  def can_create_new_work_permit?
    can_submit_work_permit_applications?
  end
  
  def active_work_permits
    work_permits.where(status: [:submitted, :under_review, :pending_department_approvals, :all_departments_approved, :approved])
  end
  
  def pending_work_permits
    work_permits.where(status: [:submitted, :under_review, :pending_department_approvals, :all_departments_approved])
  end
  
  def full_address
    [street_address, city, postal_code, country].compact.reject(&:blank?).join(', ')
  end
  
  def pending_approval?
    approval_pending?
  end
  
  def approve!(approved_by_admin)
    update!(
      approval_status: :approved,
      approved_by: approved_by_admin,
      approved_at: Time.current
    )
  end
  
  def reject!
    update!(approval_status: :rejected)
  end
  
  def suspend!
    update!(approval_status: :suspended)
  end
  
  private
  
  def set_default_approval_status
    self.approval_status ||= :pending
  end
end