# db/migrate/XXXXXX_add_fields_to_users.rb
class AddFieldsToUsers < ActiveRecord::Migration[8.0]
  def change
    # STI type column - CRITICAL for inheritance
    add_column :users, :type, :string, null: false, default: 'User'
    
    # Common fields (all user types)
    add_column :users, :full_name, :string
    add_column :users, :phone, :string
    add_column :users, :street_address, :string
    add_column :users, :city, :string
    add_column :users, :postal_code, :string
    add_column :users, :country, :string
    
    # Employer-specific fields
    add_column :users, :company_name, :string
    add_column :users, :registration_number, :string
    add_column :users, :industry, :string
    add_column :users, :employee_count, :integer
    
    # Self-employed specific fields
    add_column :users, :national_id, :string
    add_column :users, :business_type, :string
    add_column :users, :business_description, :text
    
    # Admin-specific fields - Reference to Department
    add_reference :users, :department, foreign_key: true
    add_column :users, :role, :integer
    
    # Status fields
    add_column :users, :status, :integer, default: 0, null: false
    add_column :users, :approval_status, :integer
    
    # Approval tracking
    add_column :users, :approved_at, :datetime
    add_column :users, :approved_by_id, :integer
    
    # Flexible data storage
    add_column :users, :metadata, :jsonb, default: {}
    
    # Soft delete
    add_column :users, :deleted_at, :datetime
    
    # Indexes for performance
    add_index :users, :type
    add_index :users, :registration_number
    add_index :users, :national_id
    add_index :users, :approval_status
    add_index :users, :deleted_at
    add_index :users, [:type, :approval_status]
    add_index :users, [:type, :status]
    add_index :users, [:type, :deleted_at]
    
    # Foreign key for approvals (self-referential)
    add_foreign_key :users, :users, column: :approved_by_id
  end
end