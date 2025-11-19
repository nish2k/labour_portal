# app/policies/employer_policy.rb
class EmployerPolicy < UserPolicy
  def approve?
    user.is_a?(Admin) && user.can_approve_employers?
  end
end