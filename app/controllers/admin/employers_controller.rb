# app/controllers/admin/employers_controller.rb
class Admin::EmployersController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_admin
  before_action :set_employer, only: [:show, :edit, :update, :approve, :reject, :suspend, :activate]
  
  def index
  @employers = Employer.includes(:approved_by)
  
  # Filter by status if provided
  if params[:status].present?
    @employers = @employers.where(approval_status: params[:status])
  end
  
  # Search
  if params[:search].present?
    @employers = @employers.where(
      "company_name ILIKE ? OR email ILIKE ? OR registration_number ILIKE ?",
      "%#{params[:search]}%", "%#{params[:search]}%", "%#{params[:search]}%"
    )
  end
  
  # Use Kaminari
  @employers = @employers.order(created_at: :desc).page(params[:page]).per(20)
end
  
  def show
    @work_permits = @employer.work_permits.order(created_at: :desc)
  end
  
  def edit
  end
  
  def update
    if @employer.update(employer_params)
      redirect_to admin_employer_path(@employer), notice: 'Employer updated successfully.'
    else
      render :edit, status: :unprocessable_entity
    end
  end
  
  def approve
    authorize @employer, :approve?
    
    if @employer.approve!(current_user)
      redirect_to admin_employer_path(@employer), notice: 'Employer approved successfully.'
    else
      redirect_to admin_employer_path(@employer), alert: 'Failed to approve employer.'
    end
  end
  
  def reject
    authorize @employer, :approve?
    
    if @employer.reject!
      redirect_to admin_employer_path(@employer), notice: 'Employer rejected.'
    else
      redirect_to admin_employer_path(@employer), alert: 'Failed to reject employer.'
    end
  end
  
  def suspend
    authorize @employer, :suspend?
    
    if @employer.suspend!
      redirect_to admin_employer_path(@employer), notice: 'Employer suspended.'
    else
      redirect_to admin_employer_path(@employer), alert: 'Failed to suspend employer.'
    end
  end
  
  def activate
    authorize @employer, :approve?
    
    if @employer.update(approval_status: :approved)
      redirect_to admin_employer_path(@employer), notice: 'Employer activated.'
    else
      redirect_to admin_employer_path(@employer), alert: 'Failed to activate employer.'
    end
  end
  
  private
  
  def set_employer
    @employer = Employer.find(params[:id])
  end
  
  def employer_params
    params.require(:employer).permit(
      :email, :company_name, :registration_number, :industry, :employee_count,
      :phone, :street_address, :city, :postal_code, :country
    )
  end
  
  def ensure_admin
    unless current_user.is_a?(Admin)
      redirect_to root_path, alert: "Access denied."
    end
  end
end