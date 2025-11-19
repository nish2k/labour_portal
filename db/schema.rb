# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2025_11_14_183633) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "departments", force: :cascade do |t|
    t.string "name", null: false
    t.string "code", null: false
    t.text "description"
    t.integer "status", default: 0, null: false
    t.string "contact_email"
    t.string "contact_phone"
    t.jsonb "metadata", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_departments_on_code", unique: true
    t.index ["name"], name: "index_departments_on_name"
    t.index ["status"], name: "index_departments_on_status"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "current_sign_in_at"
    t.datetime "last_sign_in_at"
    t.string "current_sign_in_ip"
    t.string "last_sign_in_ip"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "type", default: "User", null: false
    t.string "full_name"
    t.string "phone"
    t.string "street_address"
    t.string "city"
    t.string "postal_code"
    t.string "country"
    t.string "company_name"
    t.string "registration_number"
    t.string "industry"
    t.integer "employee_count"
    t.string "national_id"
    t.string "business_type"
    t.text "business_description"
    t.bigint "department_id"
    t.integer "role"
    t.integer "status", default: 0, null: false
    t.integer "approval_status"
    t.datetime "approved_at"
    t.integer "approved_by_id"
    t.jsonb "metadata", default: {}
    t.datetime "deleted_at"
    t.index ["approval_status"], name: "index_users_on_approval_status"
    t.index ["deleted_at"], name: "index_users_on_deleted_at"
    t.index ["department_id"], name: "index_users_on_department_id"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["national_id"], name: "index_users_on_national_id"
    t.index ["registration_number"], name: "index_users_on_registration_number"
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["type", "approval_status"], name: "index_users_on_type_and_approval_status"
    t.index ["type", "deleted_at"], name: "index_users_on_type_and_deleted_at"
    t.index ["type", "status"], name: "index_users_on_type_and_status"
    t.index ["type"], name: "index_users_on_type"
  end

  create_table "work_permit_approvals", force: :cascade do |t|
    t.bigint "work_permit_id", null: false
    t.bigint "department_id", null: false
    t.bigint "admin_id"
    t.integer "status", default: 0, null: false
    t.datetime "approved_at"
    t.datetime "rejected_at"
    t.text "comments"
    t.integer "approval_order"
    t.boolean "required", default: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "approved_by_id"
    t.integer "rejected_by_id"
    t.text "notes"
    t.text "rejection_reason"
    t.index ["admin_id"], name: "index_work_permit_approvals_on_admin_id"
    t.index ["approved_by_id"], name: "index_work_permit_approvals_on_approved_by_id"
    t.index ["department_id"], name: "index_work_permit_approvals_on_department_id"
    t.index ["rejected_by_id"], name: "index_work_permit_approvals_on_rejected_by_id"
    t.index ["status"], name: "index_work_permit_approvals_on_status"
    t.index ["work_permit_id", "department_id"], name: "index_work_permit_approvals_unique", unique: true
    t.index ["work_permit_id", "status"], name: "index_work_permit_approvals_on_work_permit_id_and_status"
    t.index ["work_permit_id"], name: "index_work_permit_approvals_on_work_permit_id"
  end

  create_table "work_permit_documents", force: :cascade do |t|
    t.bigint "work_permit_id", null: false
    t.integer "document_type", null: false
    t.string "file_name"
    t.bigint "file_size"
    t.string "content_type"
    t.text "description"
    t.bigint "uploaded_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["document_type"], name: "index_work_permit_documents_on_document_type"
    t.index ["uploaded_by_id"], name: "index_work_permit_documents_on_uploaded_by_id"
    t.index ["work_permit_id", "document_type"], name: "idx_on_work_permit_id_document_type_cd3b70bac7"
    t.index ["work_permit_id"], name: "index_work_permit_documents_on_work_permit_id"
  end

  create_table "work_permits", force: :cascade do |t|
    t.string "applicant_type", null: false
    t.bigint "applicant_id", null: false
    t.string "worker_first_name", null: false
    t.string "worker_last_name", null: false
    t.string "worker_middle_name"
    t.string "worker_nationality", null: false
    t.string "worker_passport_number", null: false
    t.date "worker_date_of_birth", null: false
    t.string "worker_email"
    t.string "worker_phone"
    t.text "worker_current_address"
    t.string "worker_gender"
    t.string "job_title", null: false
    t.text "job_description", null: false
    t.decimal "proposed_salary", precision: 10, scale: 2, null: false
    t.string "salary_currency", default: "XCD", null: false
    t.integer "salary_period", default: 2, null: false
    t.date "employment_start_date", null: false
    t.integer "employment_duration", null: false
    t.integer "duration_unit", default: 0, null: false
    t.text "workplace_address", null: false
    t.text "reason_for_hire", null: false
    t.text "local_recruitment_efforts"
    t.text "special_skills_required"
    t.boolean "is_renewal", default: false
    t.string "previous_permit_number"
    t.text "business_plan"
    t.text "projected_income"
    t.integer "status", default: 0, null: false
    t.datetime "submitted_at"
    t.datetime "under_review_at"
    t.datetime "sent_to_departments_at"
    t.datetime "all_departments_approved_at"
    t.datetime "approved_at"
    t.datetime "rejected_at"
    t.datetime "withdrawn_at"
    t.bigint "reviewed_by_id"
    t.bigint "sent_to_departments_by_id"
    t.bigint "approved_by_id"
    t.bigint "rejected_by_id"
    t.text "rejection_reason"
    t.text "labour_admin_notes"
    t.string "reference_number", null: false
    t.jsonb "metadata", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "permit_number"
    t.datetime "issued_at"
    t.datetime "expires_at"
    t.text "qr_code_data"
    t.datetime "collected_at"
    t.string "collected_by_name"
    t.string "collected_by_id_type"
    t.string "collected_by_id_number"
    t.bigint "recorded_by_id"
    t.integer "permit_type", default: 0, null: false
    t.integer "original_permit_id"
    t.jsonb "changes_requested", default: {}
    t.string "renewal_type"
    t.text "variation_reason"
    t.date "variation_effective_date"
    t.string "exemption_category"
    t.text "exemption_reason"
    t.text "exemption_justification"
    t.decimal "investment_amount", precision: 15, scale: 2
    t.text "investment_description"
    t.string "key_personnel_role"
    t.text "technical_expertise"
    t.date "requested_start_date"
    t.date "requested_end_date"
    t.boolean "applicant_from_caricom"
    t.decimal "processing_fee_amount", precision: 10, scale: 2
    t.boolean "processing_fee_paid", default: false, null: false
    t.datetime "processing_fee_paid_at"
    t.string "processing_fee_receipt_number"
    t.decimal "permit_fee_amount", precision: 10, scale: 2
    t.boolean "permit_fee_paid", default: false, null: false
    t.datetime "permit_fee_paid_at"
    t.string "permit_fee_receipt_number"
    t.boolean "tax_compliance_verified", default: false, null: false
    t.datetime "tax_compliance_verified_at"
    t.integer "tax_compliance_verified_by_id"
    t.text "tax_compliance_notes"
    t.boolean "social_security_compliance_verified", default: false, null: false
    t.datetime "social_security_compliance_verified_at"
    t.integer "social_security_compliance_verified_by_id"
    t.text "social_security_compliance_notes"
    t.boolean "minister_approved", default: false, null: false
    t.datetime "minister_approved_at"
    t.integer "minister_approved_by_id"
    t.boolean "cabinet_paper_generated", default: false, null: false
    t.datetime "cabinet_paper_generated_at"
    t.boolean "cabinet_approved", default: false, null: false
    t.datetime "cabinet_approved_at"
    t.integer "cabinet_approved_by_id"
    t.index ["applicant_type", "applicant_id", "status"], name: "index_work_permits_on_applicant_and_status"
    t.index ["applicant_type", "applicant_id"], name: "index_work_permits_on_applicant"
    t.index ["approved_by_id"], name: "index_work_permits_on_approved_by_id"
    t.index ["cabinet_approved"], name: "index_work_permits_on_cabinet_approved"
    t.index ["collected_at"], name: "index_work_permits_on_collected_at"
    t.index ["expires_at"], name: "index_work_permits_on_expires_at"
    t.index ["minister_approved"], name: "index_work_permits_on_minister_approved"
    t.index ["original_permit_id"], name: "index_work_permits_on_original_permit_id"
    t.index ["permit_fee_paid"], name: "index_work_permits_on_permit_fee_paid"
    t.index ["permit_number"], name: "index_work_permits_on_permit_number", unique: true
    t.index ["permit_type"], name: "index_work_permits_on_permit_type"
    t.index ["processing_fee_paid"], name: "index_work_permits_on_processing_fee_paid"
    t.index ["reference_number"], name: "index_work_permits_on_reference_number", unique: true
    t.index ["rejected_by_id"], name: "index_work_permits_on_rejected_by_id"
    t.index ["reviewed_by_id"], name: "index_work_permits_on_reviewed_by_id"
    t.index ["sent_to_departments_by_id"], name: "index_work_permits_on_sent_to_departments_by_id"
    t.index ["social_security_compliance_verified"], name: "idx_work_permits_ss_compliance_verified"
    t.index ["status", "expires_at"], name: "index_work_permits_on_status_and_expires_at"
    t.index ["status"], name: "index_work_permits_on_status"
    t.index ["submitted_at"], name: "index_work_permits_on_submitted_at"
    t.index ["tax_compliance_verified"], name: "idx_work_permits_tax_compliance_verified"
    t.index ["worker_passport_number"], name: "index_work_permits_on_worker_passport_number"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "users", "departments"
  add_foreign_key "users", "users", column: "approved_by_id"
  add_foreign_key "work_permit_approvals", "departments"
  add_foreign_key "work_permit_approvals", "users", column: "admin_id"
  add_foreign_key "work_permit_approvals", "work_permits"
  add_foreign_key "work_permit_documents", "users", column: "uploaded_by_id"
  add_foreign_key "work_permit_documents", "work_permits"
  add_foreign_key "work_permits", "users", column: "approved_by_id"
  add_foreign_key "work_permits", "users", column: "cabinet_approved_by_id"
  add_foreign_key "work_permits", "users", column: "minister_approved_by_id"
  add_foreign_key "work_permits", "users", column: "recorded_by_id"
  add_foreign_key "work_permits", "users", column: "rejected_by_id"
  add_foreign_key "work_permits", "users", column: "reviewed_by_id"
  add_foreign_key "work_permits", "users", column: "sent_to_departments_by_id"
  add_foreign_key "work_permits", "users", column: "social_security_compliance_verified_by_id"
  add_foreign_key "work_permits", "users", column: "tax_compliance_verified_by_id"
  add_foreign_key "work_permits", "work_permits", column: "original_permit_id"
end
