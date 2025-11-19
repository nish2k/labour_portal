# db/migrate/20251114120000_add_fees_compliance_and_approvals_to_work_permits.rb
class AddFeesComplianceAndApprovalsToWorkPermits < ActiveRecord::Migration[8.0]
  def change
    change_table :work_permits, bulk: true do |t|
      # --- Fees / CARICOM ---
      t.boolean :applicant_from_caricom
      t.decimal :processing_fee_amount, precision: 10, scale: 2
      t.boolean :processing_fee_paid, default: false, null: false
      t.datetime :processing_fee_paid_at
      t.string :processing_fee_receipt_number

      t.decimal :permit_fee_amount, precision: 10, scale: 2
      t.boolean :permit_fee_paid, default: false, null: false
      t.datetime :permit_fee_paid_at
      t.string :permit_fee_receipt_number

      # --- Compliance checks (IRD / SS) ---
      t.boolean :tax_compliance_verified, default: false, null: false
      t.datetime :tax_compliance_verified_at
      t.integer :tax_compliance_verified_by_id
      t.text :tax_compliance_notes

      t.boolean :social_security_compliance_verified, default: false, null: false
      t.datetime :social_security_compliance_verified_at
      t.integer :social_security_compliance_verified_by_id
      t.text :social_security_compliance_notes

      # --- Minister / Cabinet approvals ---
      t.boolean :minister_approved, default: false, null: false
      t.datetime :minister_approved_at
      t.integer :minister_approved_by_id

      t.boolean :cabinet_paper_generated, default: false, null: false
      t.datetime :cabinet_paper_generated_at

      t.boolean :cabinet_approved, default: false, null: false
      t.datetime :cabinet_approved_at
      t.integer :cabinet_approved_by_id
    end

    # Foreign keys for the various admin references
    add_foreign_key :work_permits, :users, column: :tax_compliance_verified_by_id
    add_foreign_key :work_permits, :users, column: :social_security_compliance_verified_by_id
    add_foreign_key :work_permits, :users, column: :minister_approved_by_id
    add_foreign_key :work_permits, :users, column: :cabinet_approved_by_id

    # Helpful indexes for lookups
    add_index :work_permits, :processing_fee_paid
    add_index :work_permits, :permit_fee_paid
    add_index :work_permits, :tax_compliance_verified, name: "idx_work_permits_tax_compliance_verified"
    add_index :work_permits, :social_security_compliance_verified, name: "idx_work_permits_ss_compliance_verified"
    add_index :work_permits, :minister_approved
    add_index :work_permits, :cabinet_approved
  end
end
