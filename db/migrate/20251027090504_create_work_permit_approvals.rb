# db/migrate/XXXXXX_create_work_permit_approvals.rb
class CreateWorkPermitApprovals < ActiveRecord::Migration[8.0]
  def change
    create_table :work_permit_approvals do |t|
      t.references :work_permit, null: false, foreign_key: true
      t.references :department, null: false, foreign_key: true
      t.references :admin, foreign_key: { to_table: :users }, null: true # null until someone approves/rejects
      
      # Status: 0: pending, 1: approved, 2: rejected, 3: not_required
      t.integer :status, default: 0, null: false
      
      t.datetime :approved_at
      t.datetime :rejected_at
      t.text :comments
      
      # Order of approval (optional - for sequential vs parallel approvals)
      t.integer :approval_order
      
      # Required or optional approval
      t.boolean :required, default: true

      t.timestamps
    end
    
    # One approval record per department per work permit
    add_index :work_permit_approvals, [:work_permit_id, :department_id], unique: true, name: 'index_work_permit_approvals_unique'
    add_index :work_permit_approvals, :status
    add_index :work_permit_approvals, [:work_permit_id, :status]
  end
end