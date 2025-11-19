# app/models/admin.rb
class Admin < User
  # Associations - Be very explicit to avoid namespace issues
  belongs_to :department, class_name: '::Department', foreign_key: 'department_id', optional: false
  has_many :approved_employers, class_name: 'Employer', foreign_key: :approved_by_id
  has_many :approved_self_employeds, class_name: 'SelfEmployed', foreign_key: :approved_by_id
  
  # Work Permit associations
  has_many :reviewed_work_permits, class_name: 'WorkPermit', foreign_key: :reviewed_by_id
  has_many :approved_work_permits, class_name: 'WorkPermit', foreign_key: :approved_by_id
  has_many :rejected_work_permits, class_name: 'WorkPermit', foreign_key: :rejected_by_id
  
  # Validations
  validates :full_name, presence: true
  validates :department, presence: true
  validates :role, presence: true
  
  # Callbacks
  before_validation :set_approval_status
  
  # Enums
  enum :role, {
    # Labour Department roles
    labour_admin: 0,              # Can approve employers/self-employed, disable accounts, final work permit approval
    labour_editor: 1,             # Can edit and process applications
    labour_viewer: 2,             # Read-only access
    
    # Department-specific roles
    department_head: 10,          # Head of any department
    department_officer: 11,       # Officer in any department
    
    # Super admin
    super_admin: 99               # Full system access
  }, prefix: :role
  
  enum :status, {
    active: 0,
    suspended: 1,
    inactive: 2
  }, prefix: :status
  
  # Scopes
  scope :labour_staff, -> { joins(:department).where(departments: { code: 'LABOUR' }) }
  scope :active_admins, -> { where(status: :active) }
  scope :by_department, ->(dept) { where(department: dept) }
  
  # Permission Methods - User Account Management
  def can_approve_employers?
    (role_labour_admin? && is_labour_staff?) || role_super_admin?
  end
  
  def can_approve_self_employed?
    (role_labour_admin? && is_labour_staff?) || role_super_admin?
  end
  
  def can_disable_accounts?
    (role_labour_admin? && is_labour_staff?) || role_super_admin?
  end
  
  def can_edit_applications?
    is_labour_staff? && (role_labour_admin? || role_labour_editor?) || role_super_admin?
  end
  
  def can_view_only?
    role_labour_viewer?
  end
  
  # Permission Methods - Work Permit Management
  def can_review_work_permits?
    is_labour_staff? && (role_labour_admin? || role_labour_editor?) || role_super_admin?
  end
  
  def can_send_to_departments?
    is_labour_staff? && role_labour_admin? || role_super_admin?
  end
  
  def can_approve_work_permits?
    # Department admins approve for their department
    # Labour admins give final approval
    if is_labour_staff?
      role_labour_admin? || role_super_admin?
    else
      (role_department_head? || role_department_officer?) || role_super_admin?
    end
  end
  
  def can_reject_work_permits?
    can_approve_work_permits?
  end
  
  def can_approve_for_department?(dept_code)
    return true if role_super_admin?
    return false unless dept.present?
    
    dept.code == dept_code.to_s.upcase && 
      (role_department_head? || role_department_officer?)
  end
  
  def can_final_approve_work_permit?
    (role_labour_admin? && is_labour_staff?) || role_super_admin?
  end
  
  # Helper Methods
  def dept
    # Use a different method name to avoid any potential conflicts
    @dept ||= ::Department.find_by(id: department_id)
  end
  
  def department_name
    dept&.name || 'Unknown'
  end
  
  def department_code
    dept&.code
  end
  
  def role_name
    role&.humanize&.titleize || 'Unknown'
  end
  
  def display_name
    full_name
  end
  
  def is_labour_staff?
    return false unless dept.present?
    dept.code == 'LABOUR'
  end
  
  def is_immigration?
    return false unless dept.present?
    dept.code == 'IMMIGRATION'
  end
  
  def is_police?
    return false unless dept.present?
    dept.code == 'POLICE'
  end
  
  def is_inland_revenue?
    return false unless dept.present?
    dept.code == 'INLAND_REVENUE'
  end
  
  def is_social_security?
    return false unless dept.present?
    dept.code == 'SOCIAL_SECURITY'
  end
  
  def is_department_admin?
    role_department_head? || role_department_officer?
  end
  
  # Check if admin can perform any action
  def can_perform_action?(action)
    return false unless status_active?
    
    case action
    when :approve_employers
      can_approve_employers?
    when :approve_self_employed
      can_approve_self_employed?
    when :disable_accounts
      can_disable_accounts?
    when :edit_applications
      can_edit_applications?
    when :review_work_permits
      can_review_work_permits?
    when :send_to_departments
      can_send_to_departments?
    when :approve_work_permits
      can_approve_work_permits?
    when :reject_work_permits
      can_reject_work_permits?
    when :final_approve_work_permit
      can_final_approve_work_permit?
    else
      false
    end
  end
  
  # Override needs_approval? since admins don't need approval
  def needs_approval?
    false
  end
  
  private
  
  def set_approval_status
    self.approval_status = :approved # Admins are auto-approved
  end
end