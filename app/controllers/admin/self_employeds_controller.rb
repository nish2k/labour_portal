# app/controllers/admin/self_employeds_controller.rb
class Admin::SelfEmployedsController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_admin
  before_action :set_self_employed, only: [:show, :edit, :update, :approve, :reject, :suspend, :activate]
  
  def index
  @self_employeds = SelfEmployed.includes(:approved_by)
  
  # Filter by status if provided
  if params[:status].present?
    @self_employeds = @self_employeds.where(approval_status: params[:status])
  end
  
  # Search
  if params[:search].present?
    @self_employeds = @self_employeds.where(
      "full_name ILIKE ? OR email ILIKE ? OR national_id ILIKE ?",
      "%#{params[:search]}%", "%#{params[:search]}%", "%#{params[:search]}%"
    )
  end
  
  # Use Kaminari
  @self_employeds = @self_employeds.order(created_at: :desc).page(params[:page]).per(20)
end
  
  def show
    @work_permits = @self_employed.work_permits.order(created_at: :desc)
  end
  
  def edit
  end
  
  def update
    if @self_employed.update(self_employed_params)
      redirect_to admin_self_employed_path(@self_employed), notice: 'Self-employed user updated successfully.'
    else
      render :edit, status: :unprocessable_entity
    end
  end
  
  def approve
    authorize @self_employed, :approve?
    
    if @self_employed.approve!(current_user)
      redirect_to admin_self_employed_path(@self_employed), notice: 'Self-employed user approved successfully.'
    else
      redirect_to admin_self_employed_path(@self_employed), alert: 'Failed to approve user.'
    end
  end
  
  def reject
    authorize @self_employed, :approve?
    
    if @self_employed.reject!
      redirect_to admin_self_employed_path(@self_employed), notice: 'Self-employed user rejected.'
    else
      redirect_to admin_self_employed_path(@self_employed), alert: 'Failed to reject user.'
    end
  end
  
  def suspend
    authorize @self_employed, :suspend?
    
    if @self_employed.suspend!
      redirect_to admin_self_employed_path(@self_employed), notice: 'Self-employed user suspended.'
    else
      redirect_to admin_self_employed_path(@self_employed), alert: 'Failed to suspend user.'
    end
  end
  
  def activate
    authorize @self_employed, :approve?
    
    if @self_employed.update(approval_status: :approved)
      redirect_to admin_self_employed_path(@self_employed), notice: 'Self-employed user activated.'
    else
      redirect_to admin_self_employed_path(@self_employed), alert: 'Failed to activate user.'
    end
  end
  
  private
  
  def set_self_employed
    @self_employed = SelfEmployed.find(params[:id])
  end
  
  def self_employed_params
    params.require(:self_employed).permit(
      :email, :full_name, :national_id, :business_type, :business_description,
      :phone, :street_address, :city, :postal_code, :country
    )
  end
  
  def ensure_admin
    unless current_user.is_a?(Admin)
      redirect_to root_path, alert: "Access denied."
    end
  end
end