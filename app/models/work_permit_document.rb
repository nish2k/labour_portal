# app/models/work_permit_document.rb
class WorkPermitDocument < ApplicationRecord
  # Associations
  belongs_to :work_permit
  belongs_to :uploaded_by, class_name: 'User', optional: true

  # Active Storage
  has_one_attached :file

  # Validations
  validates :document_type, presence: true
  validate :file_presence
  validate :file_content_type
  validate :file_size_validation

  # Enums
    enum :document_type, {
    passport_copy: 0,
    resume_cv: 1,
    job_offer_letter: 2,
    educational_certificates: 3,
    professional_certificates: 4,
    police_clearance: 5,
    medical_certificate: 6,
    passport_photo: 7,
    business_plan: 8,
    financial_statements: 9,

    company_registration: 10,
    business_registration: 11,
    current_permit_copy: 12,
    updated_resume: 13,
    updated_job_description: 14,
    new_job_offer_letter: 15,
    salary_justification_letter: 16,
    new_workplace_proof: 17,
    exemption_justification_letter: 18,
    investment_proof: 19,
    bank_statements: 20,
    investment_agreement: 21,
    company_structure_chart: 22,
    role_description: 23,
    qualification_certificates: 24,
    experience_letters: 25,
    technical_qualifications: 26,
    expert_recommendation_letters: 27,
    ministerial_recommendation_letter: 28,
    supporting_documents: 29,
    marriage_certificate: 30,
    spouse_citizenship_proof: 31,
    relationship_proof: 32,
    pension_proof: 33,
    retirement_documentation: 34,

    other: 99
  }, prefix: :type

  # Callbacks
  before_save :set_file_metadata, if: -> { file.attached? && file_name.blank? }

  # Public Methods

  def document_type_name
    document_type.humanize.titleize
  end

  def file_url
    Rails.application.routes.url_helpers.rails_blob_path(file, only_path: true) if file.attached?
  end

  def downloadable?
    file.attached?
  end

  # Make these attributes accessible
  def display_file_name
    file_name.presence || file&.filename&.to_s || 'Unknown'
  end

  def display_file_size
    file_size.presence || file&.byte_size || 0
  end

  private

  def file_presence
    unless file.attached?
      errors.add(:file, "must be attached")
    end
  end

  def file_content_type
    if file.attached?
      acceptable_types = ['application/pdf', 'image/png', 'image/jpeg', 'image/jpg']
      unless acceptable_types.include?(file.content_type)
        errors.add(:file, "must be a PDF, PNG, or JPG file")
      end
    end
  end

  def file_size_validation
    if file.attached? && file.byte_size > 10.megabytes
      errors.add(:file, "must be less than 10MB")
    end
  end

  def set_file_metadata
    return unless file.attached?

    self.file_name = file.filename.to_s
    self.file_size = file.byte_size
    self.content_type = file.content_type
  end
end
