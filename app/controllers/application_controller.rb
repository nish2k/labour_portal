# app/controllers/application_controller.rb
class ApplicationController < ActionController::Base
  include Pundit::Authorization
  
  # Require authentication for all actions except Devise controllers and explicitly skipped actions
  before_action :authenticate_user!, unless: :devise_controller?
  before_action :configure_permitted_parameters, if: :devise_controller?
  
  rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized
  
  # Helper methods
  helper_method :current_admin, :current_employer, :current_self_employed
  
  def current_admin
    current_user if current_user.is_a?(Admin)
  end
  
  def current_employer
    current_user if current_user.is_a?(Employer)
  end
  
  def current_self_employed
    current_user if current_user.is_a?(SelfEmployed)
  end
  
  def after_sign_in_path_for(resource)
    stored_location_for(resource) || determine_dashboard_path(resource)
  end
  
  def after_sign_up_path_for(resource)
    if resource.needs_approval?
      flash[:notice] = "Registration successful! Your account is pending approval."
    end
    determine_dashboard_path(resource)
  end
  
  def after_sign_out_path_for(resource_or_scope)
    root_path
  end
  
  private
  
  def determine_dashboard_path(resource)
    case resource
    when Admin
      admin_dashboard_path
    when Employer
      employer_root_path
    when SelfEmployed
      self_employed_dashboard_path
    else
      root_path
    end
  end
  
  def user_not_authorized
    flash[:alert] = "You are not authorized to perform this action."
    redirect_to(request.referrer || root_path)
  end
  
  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [
      :type, :full_name, :company_name, :phone, :registration_number,
      :industry, :national_id, :business_type, :country
    ])
    
    devise_parameter_sanitizer.permit(:account_update, keys: [
      :full_name, :company_name, :phone, :registration_number, :industry,
      :street_address, :city, :postal_code, :country, :employee_count,
      :national_id, :business_type, :business_description
    ])
  end
end