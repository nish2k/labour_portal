# app/models/department.rb
class Department < ApplicationRecord
  # Associations
  has_many :admins, class_name: 'Admin', foreign_key: :department_id, dependent: :restrict_with_error
  has_many :work_permit_approvals, dependent: :restrict_with_error
  has_many :work_permits, through: :work_permit_approvals
  
  # Validations
  validates :name, presence: true, uniqueness: true
  validates :code, presence: true, uniqueness: true
  validates :contact_email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  
  # Enums
  enum :status, {
    active: 0,
    inactive: 1
  }, prefix: :status
  
  # Scopes
  scope :active, -> { where(status: :active) }
  scope :alphabetical, -> { order(:name) }
  
  # Class methods for common departments
  def self.labour
    find_by(code: 'LABOUR')
  end
  
  def self.immigration
    find_by(code: 'IMMIGRATION')
  end
  
  def self.police
    find_by(code: 'POLICE')
  end
  
  def self.inland_revenue
    find_by(code: 'INLAND_REVENUE')
  end
  
  def self.social_security
    find_by(code: 'SOCIAL_SECURITY')
  end
  
  # Get all departments that need to approve work permits (scoped for work permits only)
  def self.work_permit_approval_departments
    where(code: ['IMMIGRATION', 'INLAND_REVENUE', 'SOCIAL_SECURITY']).order(:name)
  end
  
  # Instance methods
  def display_name
    name
  end
  
  def admin_count
    admins.count
  end
  
  def active_admin_count
    admins.where(status: :active).count
  end
  
  def pending_approvals_count
    work_permit_approvals.where(status: :pending).count
  end
  
  def approved_permits_count
    work_permit_approvals.where(status: :approved).count
  end
  
  def rejected_permits_count
    work_permit_approvals.where(status: :rejected).count
  end
  
  def is_labour?
    code == 'LABOUR'
  end
  
  def is_immigration?
    code == 'IMMIGRATION'
  end
  
  def is_police?
    code == 'POLICE'
  end
  
  def is_inland_revenue?
    code == 'INLAND_REVENUE'
  end
  
  def is_social_security?
    code == 'SOCIAL_SECURITY'
  end
  
  # Check if this department is required for work permit approvals
  def requires_work_permit_approval?
    ['IMMIGRATION', 'INLAND_REVENUE', 'SOCIAL_SECURITY'].include?(code)
  end
  
  def to_s
    name
  end
end