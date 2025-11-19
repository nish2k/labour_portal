# app/policies/self_employed_policy.rb
class SelfEmployedPolicy < UserPolicy
  def approve?
    user.is_a?(Admin) && user.can_approve_self_employed?
  end
end