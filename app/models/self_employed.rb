# app/models/self_employed.rb
class SelfEmployed < User
  has_many :work_permits, as: :applicant, dependent: :restrict_with_error

  # Validations
  validates :full_name, presence: true
  validates :phone, presence: true
  validates :national_id, uniqueness: true, allow_blank: true
  validates :business_type, presence: true, on: :update
  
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

  def has_active_work_permit?
    work_permits.where.not(status: [:rejected, :withdrawn]).exists?
  end
  
  def active_work_permit
    work_permits.where.not(status: [:rejected, :withdrawn]).first
  end
  
  def can_create_new_work_permit?
    approval_approved? && !has_active_work_permit?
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