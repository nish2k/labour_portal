# db/migrate/20251028000002_add_collected_fields_to_work_permits.rb
class AddCollectedFieldsToWorkPermits < ActiveRecord::Migration[8.0]
  def change
    add_column :work_permits, :collected_at, :datetime
    add_column :work_permits, :collected_by_name, :string
    add_column :work_permits, :collected_by_id_type, :string
    add_column :work_permits, :collected_by_id_number, :string
    add_column :work_permits, :recorded_by_id, :bigint
    
    add_index :work_permits, :collected_at
    add_foreign_key :work_permits, :users, column: :recorded_by_id
  end
end