# app/controllers/work_permit_documents_controller.rb
class WorkPermitDocumentsController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_applicant
  before_action :set_work_permit
  before_action :ensure_can_modify
  
  def create
    @document = @work_permit.work_permit_documents.build(document_params)
    @document.uploaded_by = current_user
    
    if @document.save
      redirect_to work_permit_path(@work_permit), notice: 'Document uploaded successfully.'
    else
      redirect_to work_permit_path(@work_permit), 
                  alert: "Failed to upload document: #{@document.errors.full_messages.join(', ')}"
    end
  end
  
  def destroy
    @document = @work_permit.work_permit_documents.find(params[:id])
    
    # Security check - only the owner can delete
    unless @document.uploaded_by == current_user || current_user.is_a?(Admin)
      redirect_to work_permit_path(@work_permit), alert: 'You cannot delete this document.'
      return
    end
    
    @document.destroy
    redirect_to work_permit_path(@work_permit), notice: 'Document deleted successfully.'
  end
  
  private
  
  def set_work_permit
    # Scope to current user's work permits for security
    @work_permit = current_user.work_permits.find(params[:work_permit_id])
  rescue ActiveRecord::RecordNotFound
    redirect_to work_permits_path, alert: 'Work permit not found.'
  end
  
  def document_params
    params.require(:work_permit_document).permit(:document_type, :description, :file)
  end
  
  def ensure_applicant
    unless current_user.is_a?(Employer) || current_user.is_a?(SelfEmployed)
      redirect_to root_path, alert: 'Access denied.'
    end
  end
  
  def ensure_can_modify
    unless @work_permit.status_draft?
      redirect_to work_permit_path(@work_permit), 
                  alert: 'Documents can only be modified for draft applications.'
    end
  end
end