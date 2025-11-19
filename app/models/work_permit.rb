# app/models/work_permit.rb
class WorkPermit < ApplicationRecord
  # Associations
  belongs_to :applicant, class_name: 'User', foreign_key: 'applicant_id'

  # Admin references
  belongs_to :reviewed_by, class_name: 'Admin', optional: true
  belongs_to :sent_to_departments_by, class_name: 'Admin', optional: true
  belongs_to :approved_by, class_name: 'Admin', optional: true
  belongs_to :rejected_by, class_name: 'Admin', optional: true
  belongs_to :recorded_by, class_name: 'Admin', optional: true

  # Permit type associations
  belongs_to :original_permit, class_name: 'WorkPermit', optional: true
  has_many :renewals, class_name: 'WorkPermit', foreign_key: :original_permit_id, dependent: :nullify

  # Department approvals
  has_many :work_permit_approvals, dependent: :destroy
  has_many :work_permit_documents, dependent: :destroy
  has_many :departments, through: :work_permit_approvals

  # Active Storage
  accepts_nested_attributes_for :work_permit_documents, allow_destroy: true

  # === ENUMS ===

  # Permit types
  enum :permit_type, {
    first_time: 0,
    renewal_variation: 1,
    exemption: 2
  }, prefix: :type

   enum :status, {
    draft: 0,
    submitted: 1,
    under_review: 2,
    pending_department_approvals: 3,
    all_departments_approved: 4,
    approved: 5,
    rejected: 6,
    withdrawn: 7,
    pending_minister_approval: 8
  }, prefix: :status

  enum :salary_period, {
    hourly: 0,
    weekly: 1,
    monthly: 2,
    yearly: 3
  }, prefix: :salary

  enum :duration_unit, {
    months: 0,
    years: 1
  }, prefix: :duration

  # === CONSTANTS ===

  EXEMPTION_CATEGORIES = {
    'investor_400k' => 'Investor - $400,000+ Investment',
    'investor_150k' => 'Investor - $150,000+ Investment (approved project)',
    'key_personnel' => 'Key Personnel',
    'technical_expert' => 'Technical Expert/Specialist',
    'ministerial' => 'Ministerial Exemption',
    'dependent_spouse' => 'Dependent Spouse of Citizen',
    'retiree' => 'Retiree',
    'other' => 'Other (specify in justification)'
  }.freeze

  # === VALIDATIONS ===

  # Basic validations
  validates :worker_first_name, presence: true
  validates :worker_last_name, presence: true
  validates :worker_nationality, presence: true
  validates :worker_passport_number, presence: true
  validates :worker_date_of_birth, presence: true
  validates :job_title, presence: true
  validates :job_description, presence: true
  validates :proposed_salary, presence: true, numericality: { greater_than: 0 }
  validates :workplace_address, presence: true
  validates :reason_for_hire, presence: true
  validates :reference_number, presence: true, uniqueness: true
  validates :permit_number, uniqueness: true, allow_nil: true
  validates :permit_type, presence: true

  # Date validations - all permits are 1 year
  validates :requested_start_date, presence: true
  validates :requested_end_date, presence: true
  validate :permit_must_be_one_year
  validate :start_date_must_be_reasonable

  # First-time validations
  validates :local_recruitment_efforts, presence: true,
            if: -> { type_first_time? && applicant_is_employer? }
  validates :business_plan, presence: true,
            if: -> { type_first_time? && applicant_is_self_employed? }

  # Renewal/Variation validations
  validates :original_permit_id, presence: true, if: :type_renewal_variation?
  validates :renewal_type, presence: true, if: :type_renewal_variation?
  validates :variation_reason, presence: true, if: :has_variations?
  validates :variation_effective_date, presence: true, if: :has_variations?
  validate :original_permit_must_be_valid, if: :type_renewal_variation?
  validate :changes_must_be_recorded, if: :has_variations?
  validate :variation_date_must_be_reasonable, if: :has_variations?

  # Exemption validations
  validates :exemption_category, presence: true, if: :type_exemption?
  validates :exemption_reason, presence: true, if: :type_exemption?
  validates :exemption_justification, presence: true, if: :type_exemption?
  validate :exemption_must_have_supporting_evidence, if: :type_exemption?

  # General validations
  validate :worker_must_be_adult
  validate :applicant_must_be_approved
  validate :self_employed_can_only_have_one_permit

  # === CALLBACKS ===

  before_validation :generate_reference_number, on: :create
  before_validation :set_permit_dates, on: :create
  before_validation :calculate_end_date, if: :requested_start_date_changed?
  after_create :create_approval_records, if: :status_submitted?
  after_commit :issue_permit_if_approved, if: :saved_change_to_status?

  # === SCOPES ===

  scope :recent, -> { order(created_at: :desc) }
  scope :for_employer, ->(employer) { where(applicant: employer) }
  scope :for_self_employed, ->(self_employed) { where(applicant: self_employed) }
  scope :pending_labour_review, -> { where(status: [:submitted, :under_review]) }
  scope :awaiting_department_approvals, -> { where(status: :pending_department_approvals) }
  scope :awaiting_final_approval, -> {where(status: [:all_departments_approved, :pending_minister_approval])}
  scope :active_applications, -> { where(status: [:submitted, :under_review, :pending_department_approvals, :all_departments_approved]) }
  scope :completed, -> { where(status: [:approved, :rejected, :withdrawn]) }
  scope :not_rejected_or_withdrawn, -> { where.not(status: [:rejected, :withdrawn]) }
  scope :issued, -> { where.not(issued_at: nil) }
  scope :collected, -> { where.not(collected_at: nil) }
  scope :pending_collection, -> { issued.where(collected_at: nil) }
  scope :active_permits, -> { issued.where('expires_at > ?', Time.current) }
  scope :expired_permits, -> { issued.where('expires_at <= ?', Time.current) }
  scope :expiring_soon, ->(days = 90) {
    where('expires_at BETWEEN ? AND ?', Date.today, days.days.from_now)
  }
  scope :renewable, -> {
    where(status: :approved)
      .where('expires_at >= ? OR expires_at IS NULL', Date.today - 3.months)
  }
  scope :variable, -> {
    where(status: :approved)
      .where('expires_at > ?', Date.today)
  }
  scope :renewable_or_variable, -> {
    where(status: :approved)
      .where('(expires_at BETWEEN ? AND ?) OR (expires_at > ?)',
             Date.today - 3.months, 6.months.from_now, Date.today)
  }

  # === APPLICANT METHODS ===

  def applicant_is_employer?
    applicant.is_a?(Employer)
  end

  def applicant_is_self_employed?
    applicant.is_a?(SelfEmployed)
  end

  def applicant_name
    return 'N/A' unless applicant.present?

    case applicant
    when Employer
      applicant.company_name.presence || 'N/A'
    when SelfEmployed
      applicant.full_name.presence || 'N/A'
    else
      'N/A'
    end
  end

  # === WORKER METHODS ===

  def worker_full_name
    [worker_first_name, worker_middle_name, worker_last_name].compact.join(' ')
  end

  def worker_age
    return nil unless worker_date_of_birth
    ((Date.today - worker_date_of_birth) / 365.25).floor
  end

  # === PERMISSION METHODS (FOR VIEWS) ===

  def can_edit?
    status_draft? || status_rejected?
  end

  def can_upload_documents?
    status_draft? || status_rejected?
  end

  # === RENEWAL/VARIATION METHODS ===

  def has_variations?
    type_renewal_variation? && renewal_type == 'with_variations'
  end

  def renewal_only?
    type_renewal_variation? && renewal_type == 'renewal_only'
  end

  def changed_fields
    return [] unless changes_requested.present?
    changes_requested.keys
  end

  def field_changed?(field_name)
    changes_requested.key?(field_name.to_s)
  end

  def field_change(field_name)
    changes_requested[field_name.to_s]
  end

  def record_change(field_name, old_value, new_value)
    self.changes_requested ||= {}
    self.changes_requested[field_name.to_s] = {
      'old' => old_value,
      'new' => new_value,
      'changed_at' => Time.current.to_s
    }
  end

  # Copy all data from original permit
  def copy_from_original_permit!
    return unless original_permit

    # Worker information
    self.worker_first_name = original_permit.worker_first_name
    self.worker_last_name = original_permit.worker_last_name
    self.worker_middle_name = original_permit.worker_middle_name
    self.worker_nationality = original_permit.worker_nationality
    self.worker_passport_number = original_permit.worker_passport_number
    self.worker_date_of_birth = original_permit.worker_date_of_birth
    self.worker_email = original_permit.worker_email
    self.worker_phone = original_permit.worker_phone
    self.worker_current_address = original_permit.worker_current_address
    self.worker_gender = original_permit.worker_gender

    # Job information
    self.job_title = original_permit.job_title
    self.job_description = original_permit.job_description
    self.proposed_salary = original_permit.proposed_salary
    self.salary_currency = original_permit.salary_currency
    self.salary_period = original_permit.salary_period
    self.workplace_address = original_permit.workplace_address

    # Employment duration - always 1 year
    self.employment_duration = 1
    self.duration_unit = :years

    # Set start date to day after original expires
    if original_permit.expires_at
      self.requested_start_date = original_permit.expires_at + 1.day
      self.employment_start_date = original_permit.expires_at + 1.day
    else
      self.requested_start_date = Date.today
      self.employment_start_date = Date.today
    end

    # Business info for self-employed
    if applicant_is_self_employed?
      self.business_plan = original_permit.business_plan
      self.projected_income = original_permit.projected_income
    end

    # Employer info
    if applicant_is_employer?
      self.special_skills_required = original_permit.special_skills_required
      self.reason_for_hire = original_permit.reason_for_hire
    end
  end

  # Detect what changed compared to original permit
  def detect_changes!
    return unless original_permit

    self.changes_requested = {}

    change_fields = {
      'worker_first_name' => 'Worker First Name',
      'worker_last_name' => 'Worker Last Name',
      'worker_middle_name' => 'Worker Middle Name',
      'worker_email' => 'Worker Email',
      'worker_phone' => 'Worker Phone',
      'worker_current_address' => 'Worker Address',
      'job_title' => 'Job Title',
      'job_description' => 'Job Description',
      'proposed_salary' => 'Salary',
      'salary_currency' => 'Currency',
      'salary_period' => 'Salary Period',
      'workplace_address' => 'Workplace Address'
    }

    change_fields.each do |field, _label|
      old_val = original_permit.send(field)
      new_val = self.send(field)

      if field == 'proposed_salary'
        old_val = old_val.to_f if old_val
        new_val = new_val.to_f if new_val
      end

      if old_val.to_s.strip != new_val.to_s.strip
        record_change(field, old_val, new_val)
      end
    end

    if changes_requested.any?
      self.renewal_type = 'with_variations' unless renewal_type == 'renewal_only'
    end
  end

  # === EXEMPTION / HIGH-LEVEL APPROVAL METHODS ===

  def exemption_category_display
    EXEMPTION_CATEGORIES[exemption_category] || exemption_category&.humanize
  end

  def investor_exemption?
    exemption_category.to_s.starts_with?('investor_')
  end

  def key_personnel_exemption?
    exemption_category == 'key_personnel'
  end

  def technical_expert_exemption?
    exemption_category == 'technical_expert'
  end

  # All substantive permits (first-time, renewal/variation, exemption) require Minister sign-off
  def minister_signoff_required?
    type_first_time? || type_renewal_variation? || type_exemption?
  end

  # Cabinet / ExCo sign-off required only for investor exemptions
  def cabinet_signoff_required?
    type_exemption? && %w[investor_400k investor_150k].include?(exemption_category)
  end

  # === PERMIT VALIDITY METHODS ===

  def days_until_expiry
    return nil unless expires_at
    (expires_at.to_date - Date.today).to_i
  end

  def expiring_soon?
    days_until_expiry && days_until_expiry <= 90 && days_until_expiry > 0
  end

  def expired?
    expires_at && expires_at < Date.today
  end

  def renewable?
    status_approved? && expires_at && expires_at >= Date.today - 3.months
  end

  def variable?
    status_approved? && expires_at && expires_at > Date.today
  end

  def renewable_or_variable?
    renewable? || variable?
  end

  def active_permit?
    issued_at.present? && expires_at.present? && expires_at > Time.current && status_approved?
  end

  def expired_permit?
    issued_at.present? && expires_at.present? && expires_at <= Time.current
  end

  def permit_issued?
    issued_at.present? && permit_number.present?
  end

  # === DOCUMENT REQUIREMENTS ===

  def required_documents
    base_documents = %w[passport_copy passport_photo]
    docs = base_documents.dup

    case permit_type
    when 'first_time'
      docs += %w[resume_cv educational_certificates police_clearance medical_certificate]

      if applicant_is_employer?
        docs += %w[job_offer_letter company_registration]
      elsif applicant_is_self_employed?
        docs += %w[business_plan financial_statements business_registration]
      end

    when 'renewal_variation'
      docs += %w[current_permit_copy updated_resume]

      if has_variations?
        if field_changed?('job_title') || field_changed?('job_description')
          docs << 'updated_job_description'
          docs << 'new_job_offer_letter' if applicant_is_employer?
        end

        if field_changed?('proposed_salary')
          docs << 'salary_justification_letter'
        end

        if field_changed?('workplace_address')
          docs << 'new_workplace_proof'
        end
      end

    when 'exemption'
      docs += %w[exemption_justification_letter]

      case exemption_category
      when 'investor_400k', 'investor_150k'
        docs += %w[
          investment_proof
          bank_statements
          investment_agreement
          business_registration
          financial_statements
        ]
      when 'key_personnel'
        docs += %w[
          company_structure_chart
          role_description
          qualification_certificates
          experience_letters
        ]
      when 'technical_expert'
        docs += %w[
          technical_qualifications
          professional_certificates
          experience_letters
          expert_recommendation_letters
        ]
      when 'ministerial'
        docs += %w[
          ministerial_recommendation_letter
          supporting_documents
        ]
      when 'dependent_spouse'
        docs += %w[
          marriage_certificate
          spouse_citizenship_proof
          relationship_proof
        ]
      when 'retiree'
        docs += %w[
          pension_proof
          bank_statements
          retirement_documentation
        ]
      else
        docs << 'supporting_documents'
      end
    end

    docs.uniq
  end

  def uploaded_document_types
    work_permit_documents.pluck(:document_type).map(&:to_s)
  end

  def missing_documents
    required_documents - uploaded_document_types
  end

  def has_all_required_documents?
    missing_documents.empty?
  end

  # === DISPLAY HELPERS ===

  def permit_type_display
    case permit_type
    when 'first_time' then 'First Time Application'
    when 'renewal_variation' then has_variations? ? 'Renewal with Variations' : 'Renewal'
    when 'exemption' then 'Exemption Application'
    else permit_type.humanize
    end
  end

  def permit_type_icon
    case permit_type
    when 'first_time' then 'ti-file-plus'
    when 'renewal_variation' then has_variations? ? 'ti-refresh-alert' : 'ti-refresh'
    when 'exemption' then 'ti-shield-check'
    else 'ti-file'
    end
  end

  def permit_type_badge_class
    case permit_type
    when 'first_time' then 'bg-blue'
    when 'renewal_variation' then has_variations? ? 'bg-cyan' : 'bg-green'
    when 'exemption' then 'bg-yellow'
    else 'bg-secondary'
    end
  end

  def status_badge_class
    case status
    when 'draft' then 'bg-secondary'
    when 'submitted' then 'bg-info'
    when 'under_review' then 'bg-cyan'
    when 'pending_department_approvals' then 'bg-yellow'
    when 'all_departments_approved' then 'bg-lime'
    when 'approved' then 'bg-green'
    when 'rejected' then 'bg-red'
    when 'withdrawn' then 'bg-orange'
    else 'bg-secondary'
    end
  end

  def status_display_name
    status.humanize.titleize
  end

  # === PERMIT NUMBER & ISSUANCE ===

  def generate_permit_number
    return permit_number if permit_number.present?

    # Format: WP-YYYY-XXXXXX (e.g., WP-2025-000123)
    year = Date.current.year
    last_permit = WorkPermit.where("permit_number LIKE ?", "WP-#{year}-%")
                            .order(permit_number: :desc)
                            .first

    if last_permit && last_permit.permit_number =~ /WP-(\d{4})-(\d{6})/
      last_year = $1.to_i
      last_sequence = $2.to_i

      if last_year == year
        sequence = last_sequence + 1
      else
        sequence = 1
      end
    else
      sequence = 1
    end

    "WP-#{year}-#{sequence.to_s.rjust(6, '0')}"
  end

  def issue_permit!
    return if issued_at.present?

    self.permit_number = generate_permit_number
    self.issued_at = Time.current
    self.expires_at = calculate_expiry_date
    self.qr_code_data = verification_url
    save!

    # TODO: Send notification email
    # WorkPermitMailer.permit_issued(self).deliver_later
  end

  def verification_url
    host = if Rails.env.development?
      'localhost:3000'
    elsif Rails.application.config.action_mailer.default_url_options[:host]
      Rails.application.config.action_mailer.default_url_options[:host]
    else
      'localhost:3000'
    end

    Rails.application.routes.url_helpers.verify_work_permits_url(
      permit_number: permit_number,
      host: host,
      protocol: Rails.env.production? ? 'https' : 'http'
    )
  end

  def mark_as_collected!(admin:, collected_by_name:, id_type:, id_number:)
    update!(
      collected_at: Time.current,
      collected_by_name: collected_by_name,
      collected_by_id_type: id_type,
      collected_by_id_number: id_number,
      recorded_by_id: admin.id
    )
  end

  def collected?
    collected_at.present?
  end

  # === STATE TRANSITIONS ===

  def can_submit?
    status_draft? && valid? && applicant.approval_approved?
  end

  def can_move_to_under_review?(admin)
    status_submitted? && admin.is_labour_staff? && admin.can_edit_applications?
  end

  def can_send_to_departments?(admin)
    status_under_review? && admin.is_labour_staff? && admin.can_approve_employers?
  end

    def can_give_final_approval?(admin)
    (status_pending_minister_approval? || status_all_departments_approved?) &&
      admin.is_labour_staff? && admin.can_approve_employers?
  end

  def can_reject?(admin)
    !status_approved? && !status_rejected? && !status_withdrawn? &&
      admin.is_labour_staff? && admin.can_approve_employers?
  end

  def can_withdraw?
    applicant && (status_submitted? || status_under_review? || status_pending_department_approvals?)
  end

  def submit!
    return false unless can_submit?

    transaction do
      update!(
        status: :submitted,
        submitted_at: Time.current
      )
      create_approval_records
    end
  end

  def move_to_under_review!(admin)
    return false unless can_move_to_under_review?(admin)

    update!(
      status: :under_review,
      under_review_at: Time.current,
      reviewed_by: admin
    )
  end

  def send_to_departments!(admin)
    return false unless can_send_to_departments?(admin)

    update!(
      status: :pending_department_approvals,
      sent_to_departments_at: Time.current,
      sent_to_departments_by: admin
    )
  end

  def check_all_departments_approved!
    return unless all_departments_approved? && status_pending_department_approvals?
    update!(
      status: :pending_minister_approval,
      all_departments_approved_at: Time.current
    )
  end

  def give_final_approval!(admin)
    return false unless can_give_final_approval?(admin)

    update!(
      status: :approved,
      approved_at: Time.current,
      approved_by: admin
    )
  end

  def reject!(admin, reason)
    return false unless can_reject?(admin)
    return false if reason.blank?

    update!(
      status: :rejected,
      rejected_at: Time.current,
      rejected_by: admin,
      rejection_reason: reason
    )
  end

  def withdraw!
    return false unless can_withdraw?

    update!(
      status: :withdrawn,
      withdrawn_at: Time.current
    )
  end

  # === APPROVAL TRACKING ===

  def all_departments_approved?
    work_permit_approvals.required.where(status: [:pending, :rejected]).none?
  end

  def approval_for_department(department)
    work_permit_approvals.find_by(department: department)
  end

  def department_approval_status(department)
    approval = approval_for_department(department)
    approval&.status || 'not_created'
  end

  def approval_progress_percentage
    return 0 if work_permit_approvals.none?

    total = work_permit_approvals.required.count
    approved = work_permit_approvals.required.where(status: :approved).count

    (approved.to_f / total * 100).round
  end

  private

  # === PRIVATE VALIDATIONS ===

  def original_permit_must_be_valid
    if original_permit_id.present?
      unless original_permit && original_permit.status_approved?
        errors.add(:original_permit_id, "must be an approved permit")
      end

      if original_permit && original_permit.applicant != applicant
        errors.add(:original_permit_id, "must belong to the same applicant")
      end

      if original_permit && original_permit.worker_passport_number != worker_passport_number
        errors.add(:original_permit_id, "must be for the same worker")
      end
    end
  end

  def changes_must_be_recorded
    if has_variations? && (changes_requested.blank? || changes_requested.empty?)
      errors.add(:base, "No changes detected. Please modify at least one field or select 'Renewal Only'.")
    end
  end

  def variation_date_must_be_reasonable
    if variation_effective_date.present?
      if variation_effective_date < Date.today
        errors.add(:variation_effective_date, "cannot be in the past")
      end

      if variation_effective_date > 1.year.from_now
        errors.add(:variation_effective_date, "cannot be more than 1 year in the future")
      end
    end
  end

  def exemption_must_have_supporting_evidence
    return unless type_exemption?

    case exemption_category
    when 'investor_400k', 'investor_150k'
      if investment_amount.blank?
        errors.add(:investment_amount, "must be specified for investor exemptions")
      elsif exemption_category == 'investor_400k' && investment_amount < 400_000
        errors.add(:investment_amount, "must be at least $400,000 for this category")
      elsif exemption_category == 'investor_150k' && investment_amount < 150_000
        errors.add(:investment_amount, "must be at least $150,000 for this category")
      end

      if investment_description.blank?
        errors.add(:investment_description, "must describe the investment")
      end

    when 'key_personnel'
      if key_personnel_role.blank?
        errors.add(:key_personnel_role, "must specify the key role")
      end

    when 'technical_expert'
      if technical_expertise.blank?
        errors.add(:technical_expertise, "must describe technical expertise")
      end
    end
  end

  def permit_must_be_one_year
    if requested_start_date.present? && requested_end_date.present?
      duration = (requested_end_date - requested_start_date).to_i

      # Allow 364-366 days (to account for leap years)
      unless duration.between?(364, 366)
        errors.add(:requested_end_date, "must be exactly 1 year from start date")
      end
    end
  end

  def start_date_must_be_reasonable
    return unless requested_start_date.present?

    # For first-time applications
    if type_first_time?
      if requested_start_date < Date.today
        errors.add(:requested_start_date, "cannot be in the past")
      end

      if requested_start_date > 6.months.from_now
        errors.add(:requested_start_date, "cannot be more than 6 months in the future")
      end
    end

    # For renewals/variations
    if type_renewal_variation? && original_permit
      if renewal_only?
        if original_permit.expires_at
          expected_start = original_permit.expires_at.to_date + 1.day
          if (requested_start_date - expected_start).abs > 30
            errors.add(
              :requested_start_date,
              "should be close to when the original permit expires (#{original_permit.expires_at.strftime('%B %d, %Y')})"
            )
          end
        end
      else
        if original_permit.expires_at
          earliest_allowed = Date.today
          latest_allowed = original_permit.expires_at.to_date + 6.months

          unless requested_start_date.between?(earliest_allowed, latest_allowed)
            errors.add(
              :requested_start_date,
              "must be between today and 6 months after current permit expires (#{latest_allowed.strftime('%B %d, %Y')})"
            )
          end
        end
      end
    end
  end

  def worker_must_be_adult
    if worker_date_of_birth.present? && worker_age && worker_age < 18
      errors.add(:worker_date_of_birth, "worker must be at least 18 years old")
    end
  end

  def applicant_must_be_approved
    if applicant && applicant.respond_to?(:approval_approved?) && !applicant.approval_approved?
      errors.add(:base, "Your account must be approved before you can submit work permit applications")
    end
  end

  def self_employed_can_only_have_one_permit
    if applicant_is_self_employed?
      existing_permits = WorkPermit.where(applicant: applicant)
                                   .where.not(id: id)
                                   .where.not(status: [:rejected, :withdrawn])

      if existing_permits.exists?
        errors.add(:base, "Self-employed applicants can only create one work permit application at a time.")
      end
    end
  end

  # === PRIVATE CALLBACKS ===

  def set_permit_dates
    if requested_start_date.blank?
      if type_renewal_variation? && original_permit&.expires_at
        self.requested_start_date = original_permit.expires_at.to_date + 1.day
      elsif employment_start_date.present?
        self.requested_start_date = employment_start_date
      else
        self.requested_start_date = Date.today
      end
    end

    self.employment_start_date = requested_start_date if employment_start_date.blank?

    calculate_end_date
  end

  def calculate_end_date
    if requested_start_date.present? && requested_end_date.blank?
      self.requested_end_date = requested_start_date + 1.year - 1.day
      self.employment_duration = 1
      self.duration_unit = :years
    end
  end

  def calculate_expiry_date
    if requested_start_date && requested_start_date > issued_at.to_date
      requested_start_date + 1.year - 1.day
    else
      issued_at + 1.year - 1.day
    end
  end

  def issue_permit_if_approved
    if status_approved? && !permit_issued?
      issue_permit!
    end
  end

  def generate_reference_number
    return if reference_number.present?

    year = Date.current.year
    last_permit = WorkPermit.where("reference_number LIKE ?", "WP-#{year}-%").order(:reference_number).last

    if last_permit && last_permit.reference_number
      last_number = last_permit.reference_number.split('-').last.to_i
      new_number = last_number + 1
    else
      new_number = 1
    end

    self.reference_number = "WP-#{year}-#{new_number.to_s.rjust(6, '0')}"
  end

  def create_approval_records
    return if work_permit_approvals.any?

    departments_to_approve = [
      Department.immigration,
      Department.inland_revenue,
      Department.social_security
    ].compact

    departments_to_approve.each_with_index do |department, index|
      work_permit_approvals.create!(
        department: department,
        approval_order: index + 1,
        status: :pending,
        required: true
      )
    end
  end
end
