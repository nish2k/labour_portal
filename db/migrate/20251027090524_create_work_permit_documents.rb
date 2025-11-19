# db/migrate/XXXXXX_create_work_permit_documents.rb
class CreateWorkPermitDocuments < ActiveRecord::Migration[8.0]
  def change
    create_table :work_permit_documents do |t|
      t.references :work_permit, null: false, foreign_key: true
      
      # Document type
      t.integer :document_type, null: false
      # Types:
      # 0: passport_copy
      # 1: resume_cv
      # 2: job_offer_letter (employer only)
      # 3: educational_certificates
      # 4: professional_certificates
      # 5: police_clearance
      # 6: medical_certificate
      # 7: passport_photo
      # 8: business_plan (self-employed only)
      # 9: financial_statements (self-employed only)
      # 99: other
      
      # File metadata (Active Storage will handle actual file)
      t.string :file_name
      t.bigint :file_size
      t.string :content_type
      t.text :description
      
      # Upload tracking
      t.references :uploaded_by, foreign_key: { to_table: :users }, null: true

      t.timestamps
    end
    
    add_index :work_permit_documents, :document_type
    add_index :work_permit_documents, [:work_permit_id, :document_type]
  end
end