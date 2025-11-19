# app/controllers/users/registrations_controller.rb
class Users::RegistrationsController < Devise::RegistrationsController
  before_action :configure_sign_up_params, only: [:create]
  before_action :configure_account_update_params, only: [:update]
  skip_before_action :authenticate_user!, only: [:new, :create, :select_type]

  # GET /resource/sign_up
  def select_type
    # This will render app/views/devise/registrations/select_type.html.erb
  end
  
  # Override new to check for type parameter
  def new
    if params[:type].blank?
      redirect_to select_registration_type_path
      return
    end
    
    unless ['employer', 'self_employed'].include?(params[:type])
      redirect_to select_registration_type_path
      return
    end
    
    super
  end

  # POST /resource
  def create
    super
  end

  # GET /resource/edit
  def edit
    super
  end

  # PUT /resource
  def update
    super
  end

  # DELETE /resource
  def destroy
    super
  end

  protected

  # If you have extra params to permit, append them to the sanitizer.
  def configure_sign_up_params
    devise_parameter_sanitizer.permit(:sign_up, keys: [
      :type, :full_name, :company_name, :phone, :registration_number,
      :industry, :national_id, :business_type, :country
    ])
  end

  # If you have extra params to permit, append them to the sanitizer.
  def configure_account_update_params
    devise_parameter_sanitizer.permit(:account_update, keys: [
      :full_name, :company_name, :phone, :registration_number, :industry,
      :street_address, :city, :postal_code, :country, :employee_count,
      :national_id, :business_type, :business_description
    ])
  end

  def after_sign_up_path_for(resource)
    if resource.needs_approval?
      flash[:notice] = "Registration successful! Your account is pending approval."
    end
    
    case resource
    when Admin
      admin_dashboard_path
    when Employer
      employer_dashboard_path
    when SelfEmployed
      self_employed_dashboard_path
    else
      root_path
    end
  end

  def after_update_path_for(resource)
    case resource
    when Admin
      admin_dashboard_path
    when Employer
      employer_dashboard_path
    when SelfEmployed
      self_employed_dashboard_path
    else
      root_path
    end
  end
end