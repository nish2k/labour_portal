# db/migrate/20251028000001_add_permit_card_fields_to_work_permits.rb
class AddPermitCardFieldsToWorkPermits < ActiveRecord::Migration[8.0]
  def change
    add_column :work_permits, :permit_number, :string
    add_column :work_permits, :issued_at, :datetime
    add_column :work_permits, :expires_at, :datetime
    add_column :work_permits, :qr_code_data, :text
    
    add_index :work_permits, :permit_number, unique: true
  end
end