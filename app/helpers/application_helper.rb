# app/helpers/application_helper.rb
module ApplicationHelper
  def status_badge(status)
    status_classes = {
      'draft' => 'bg-secondary',
      'submitted' => 'bg-info',
      'under_review' => 'bg-warning',
      'pending_department_approvals' => 'bg-warning',
      'all_departments_approved' => 'bg-success-lt',
      'approved' => 'bg-success-lt',
      'rejected' => 'bg-danger-lt',
      'withdrawn' => 'bg-secondary',
      'issued' => 'bg-success',
      'active' => 'bg-success',
      'expired' => 'bg-danger',
      'cancelled' => 'bg-danger'
    }
    
    badge_class = status_classes[status.to_s] || 'bg-secondary'
    status_text = status.to_s.humanize
    
    content_tag(:span, status_text, class: "badge #{badge_class}")
  end
end