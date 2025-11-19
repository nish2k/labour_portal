# app/helpers/admin/admins_helper.rb
module Admin::AdminsHelper
  def role_options_for_department(department)
    return [] unless department
    
    if department.code == 'LABOUR'
      # Labour department gets all labour-specific roles
      [
        ['Labour Admin', 'labour_admin'],
        ['Labour Editor', 'labour_editor'],
        ['Labour Viewer', 'labour_viewer']
      ]
    else
      # Other departments only get department head and officer
      [
        ['Department Head', 'department_head'],
        ['Department Officer', 'department_officer']
      ]
    end
  end
end