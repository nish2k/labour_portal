# db/migrate/XXXXXX_restructure_work_permit_types.rb
class RestructureWorkPermitTypes < ActiveRecord::Migration[8.0]
  def change
    # Add permit type enum
    add_column :work_permits, :permit_type, :integer, default: 0, null: false
    add_index :work_permits, :permit_type
    
    # === RENEWAL/VARIATION FIELDS ===
    # Link to original permit for renewals/variations
    add_column :work_permits, :original_permit_id, :integer
    add_index :work_permits, :original_permit_id
    add_foreign_key :work_permits, :work_permits, column: :original_permit_id
    
    # Track what changed (JSON structure)
    add_column :work_permits, :changes_requested, :jsonb, default: {}
    add_column :work_permits, :renewal_type, :string # 'renewal_only', 'with_variations'
    add_column :work_permits, :variation_reason, :text
    add_column :work_permits, :variation_effective_date, :date
    
    # === EXEMPTION FIELDS ===
    add_column :work_permits, :exemption_category, :string
    add_column :work_permits, :exemption_reason, :text
    add_column :work_permits, :exemption_justification, :text
    add_column :work_permits, :investment_amount, :decimal, precision: 15, scale: 2
    add_column :work_permits, :investment_description, :text
    add_column :work_permits, :key_personnel_role, :string
    add_column :work_permits, :technical_expertise, :text
    
    # === PERMIT VALIDITY FIELDS ===
    # All permits are valid for 1 year
    add_column :work_permits, :requested_start_date, :date
    add_column :work_permits, :requested_end_date, :date
    
    # Add index for expiring permits
    add_index :work_permits, :expires_at
    add_index :work_permits, [:status, :expires_at]
  end
end