# app/models/user.rb
class User < ApplicationRecord
  # Devise modules
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :trackable
  
  # Paranoia for soft deletes
  acts_as_paranoid
  
  # Associations
  belongs_to :approved_by, class_name: 'Admin', optional: true
  
  # Validations
  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :type, presence: true, inclusion: { in: %w[Admin Employer SelfEmployed] }
  
  # Scopes
  scope :active, -> { where(status: 0) }
  scope :pending_approval, -> { where(approval_status: 0) }
  scope :approved_users, -> { where(approval_status: 1) }
  scope :by_type, ->(type) { where(type: type) }
  
  # Methods
  def user_type
    self.class.name.underscore.to_sym
  end
  
  def display_name
    full_name.presence || company_name.presence || email
  end
  
  def needs_approval?
    is_a?(Employer) || is_a?(SelfEmployed)
  end
  
  def active?
    status == 0
  end
end