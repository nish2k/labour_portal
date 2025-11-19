# app/policies/user_policy.rb
class UserPolicy < ApplicationPolicy
  def index?
    user.is_a?(Admin) && (user.role_labour_admin? || user.role_super_admin?)
  end
  
  def show?
    user.is_a?(Admin) || record == user
  end
  
  def update?
    user.is_a?(Admin) && user.can_edit_applications? || record == user
  end
  
  def destroy?
    user.is_a?(Admin) && user.can_disable_accounts?
  end
  
  def approve?
    user.is_a?(Admin) && user.can_approve_employers?
  end
  
  def suspend?
    user.is_a?(Admin) && user.can_disable_accounts?
  end
end