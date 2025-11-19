# db/migrate/XXXXXX_create_work_permits.rb
class CreateWorkPermits < ActiveRecord::Migration[8.0]
  def change
    create_table :work_permits do |t|
      # Polymorphic association - can belong to Employer OR SelfEmployed
      t.references :applicant, polymorphic: true, null: false, index: true
      
      # Worker Information
      t.string :worker_first_name, null: false
      t.string :worker_last_name, null: false
      t.string :worker_middle_name
      t.string :worker_nationality, null: false
      t.string :worker_passport_number, null: false
      t.date :worker_date_of_birth, null: false
      t.string :worker_email
      t.string :worker_phone
      t.text :worker_current_address
      t.string :worker_gender
      
      # Job Information
      t.string :job_title, null: false
      t.text :job_description, null: false
      t.decimal :proposed_salary, precision: 10, scale: 2, null: false
      t.string :salary_currency, default: 'XCD', null: false
      t.integer :salary_period, default: 2, null: false # 0: hourly, 1: weekly, 2: monthly, 3: yearly
      t.date :employment_start_date, null: false
      t.integer :employment_duration, null: false
      t.integer :duration_unit, default: 0, null: false # 0: months, 1: years
      t.text :workplace_address, null: false
      
      # Application Details
      t.text :reason_for_hire, null: false
      t.text :local_recruitment_efforts # Required for employers
      t.text :special_skills_required
      t.boolean :is_renewal, default: false
      t.string :previous_permit_number
      
      # For Self-Employed applicants
      t.text :business_plan # Self-employed business plan
      t.text :projected_income # Self-employed projected income
      
      # Status tracking
      t.integer :status, default: 0, null: false
      # 0: draft
      # 1: submitted (pending labour review)
      # 2: under_review (labour is reviewing)
      # 3: pending_department_approvals (sent to Immigration, Police, IRD, Social Security)
      # 4: all_departments_approved (all departments approved, pending final labour approval)
      # 5: approved (final approval by labour admin)
      # 6: rejected
      # 7: withdrawn
      
      # Timestamps
      t.datetime :submitted_at
      t.datetime :under_review_at
      t.datetime :sent_to_departments_at
      t.datetime :all_departments_approved_at
      t.datetime :approved_at
      t.datetime :rejected_at
      t.datetime :withdrawn_at
      
      # Who moved it through stages
      t.references :reviewed_by, foreign_key: { to_table: :users }
      t.references :sent_to_departments_by, foreign_key: { to_table: :users }
      t.references :approved_by, foreign_key: { to_table: :users }
      t.references :rejected_by, foreign_key: { to_table: :users }
      
      # Rejection/notes
      t.text :rejection_reason
      t.text :labour_admin_notes
      
      # Reference number (auto-generated)
      t.string :reference_number, null: false, index: { unique: true }
      
      # Metadata
      t.jsonb :metadata, default: {}

      t.timestamps
    end
    
    # Indexes
    add_index :work_permits, :status
    add_index :work_permits, :submitted_at
    add_index :work_permits, [:applicant_type, :applicant_id, :status], name: 'index_work_permits_on_applicant_and_status'
    add_index :work_permits, :worker_passport_number
  end
end