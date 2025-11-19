class AddApprovalColumnsToWorkPermitApprovals < ActiveRecord::Migration[8.0]
  def change
    add_column :work_permit_approvals, :approved_by_id, :integer
    add_column :work_permit_approvals, :rejected_by_id, :integer
    add_column :work_permit_approvals, :notes, :text
    add_column :work_permit_approvals, :rejection_reason, :text
    
    # Only add these if they don't exist (commenting out since they already exist)
    # add_column :work_permit_approvals, :approved_at, :datetime
    # add_column :work_permit_approvals, :rejected_at, :datetime
    
    add_index :work_permit_approvals, :approved_by_id
    add_index :work_permit_approvals, :rejected_by_id
  end
end