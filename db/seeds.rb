# db/seeds.rb
puts "🌱 Seeding database..."
puts "=" * 50

# Create Departments FIRST
puts "\n📁 Creating Departments..."
labour_dept = Department.create!(
  code: 'LABOUR',
  name: 'Labour Department',
  description: 'Ministry of Labour - Main department handling employment and labour matters',
  contact_email: 'labour@gov.ms',
  contact_phone: '664-491-2000',
  status: :active
)
puts "✓ Created: #{labour_dept.name}"

immigration_dept = Department.create!(
  code: 'IMMIGRATION',
  name: 'Immigration Department',
  description: 'Handles immigration approvals for work permits',
  contact_email: 'immigration@gov.ms',
  contact_phone: '664-491-2001',
  status: :active
)
puts "✓ Created: #{immigration_dept.name}"

police_dept = Department.create!(
  code: 'POLICE',
  name: 'Police Department',
  description: 'Provides police clearance and background checks',
  contact_email: 'police@gov.ms',
  contact_phone: '664-491-2002',
  status: :active
)
puts "✓ Created: #{police_dept.name}"

ird_dept = Department.create!(
  code: 'INLAND_REVENUE',
  name: 'Inland Revenue Department',
  description: 'Handles tax compliance verification',
  contact_email: 'ird@gov.ms',
  contact_phone: '664-491-2003',
  status: :active
)
puts "✓ Created: #{ird_dept.name}"

social_security_dept = Department.create!(
  code: 'SOCIAL_SECURITY',
  name: 'Social Security Department',
  description: 'Manages social security compliance',
  contact_email: 'socialsecurity@gov.ms',
  contact_phone: '664-491-2004',
  status: :active
)
puts "✓ Created: #{social_security_dept.name}"

puts "\n👥 Creating Admin Users..."

# Super Admin
super_admin = Admin.create!(
  email: 'admin@labour.gov.ms',
  password: 'Password123!',
  password_confirmation: 'Password123!',
  full_name: 'Super Administrator',
  department: labour_dept,
  role: :super_admin,
  status: :active
)
puts "✓ #{super_admin.email}"

# Labour Department Users
labour_admin = Admin.create!(
  email: 'labour.admin@labour.gov.ms',
  password: 'Password123!',
  password_confirmation: 'Password123!',
  full_name: 'John Smith',
  department: labour_dept,
  role: :labour_admin,
  status: :active
)
puts "✓ #{labour_admin.email}"

labour_editor = Admin.create!(
  email: 'labour.editor@labour.gov.ms',
  password: 'Password123!',
  password_confirmation: 'Password123!',
  full_name: 'Jane Doe',
  department: labour_dept,
  role: :labour_editor,
  status: :active
)
puts "✓ #{labour_editor.email}"

labour_viewer = Admin.create!(
  email: 'labour.viewer@labour.gov.ms',
  password: 'Password123!',
  password_confirmation: 'Password123!',
  full_name: 'Bob Wilson',
  department: labour_dept,
  role: :labour_viewer,
  status: :active
)
puts "✓ #{labour_viewer.email}"

# Immigration Officer
immigration = Admin.create!(
  email: 'immigration@gov.ms',
  password: 'Password123!',
  password_confirmation: 'Password123!',
  full_name: 'Maria Garcia',
  department: immigration_dept,
  role: :department_officer,
  status: :active
)
puts "✓ #{immigration.email}"

# Police Officer
police = Admin.create!(
  email: 'police@gov.ms',
  password: 'Password123!',
  password_confirmation: 'Password123!',
  full_name: 'David Brown',
  department: police_dept,
  role: :department_officer,
  status: :active
)
puts "✓ #{police.email}"

# Inland Revenue Officer
ird = Admin.create!(
  email: 'ird@gov.ms',
  password: 'Password123!',
  password_confirmation: 'Password123!',
  full_name: 'Sarah Johnson',
  department: ird_dept,
  role: :department_officer,
  status: :active
)
puts "✓ #{ird.email}"

# Social Security Officer
social_security = Admin.create!(
  email: 'socialsecurity@gov.ms',
  password: 'Password123!',
  password_confirmation: 'Password123!',
  full_name: 'Michael Lee',
  department: social_security_dept,
  role: :department_officer,
  status: :active
)
puts "✓ #{social_security.email}"

puts "\n🏢 Creating Employers..."

# Approved Employer
approved_employer = Employer.create!(
  email: 'acme@company.com',
  password: 'Password123!',
  password_confirmation: 'Password123!',
  company_name: 'ACME Corporation',
  registration_number: 'REG-2024-001',
  phone: '664-491-1234',
  industry: 'Technology',
  street_address: '123 Main Street',
  city: 'Plymouth',
  postal_code: 'MSR1234',
  country: 'Montserrat',
  employee_count: 50,
  approval_status: :approved,
  approved_by: labour_admin,
  approved_at: Time.current
)
puts "✓ #{approved_employer.email} (Approved)"

# Pending Employer
pending_employer = Employer.create!(
  email: 'newco@company.com',
  password: 'Password123!',
  password_confirmation: 'Password123!',
  company_name: 'New Company Ltd',
  registration_number: 'REG-2024-002',
  phone: '664-491-5678',
  industry: 'Construction',
  country: 'Montserrat',
  approval_status: :pending
)
puts "✓ #{pending_employer.email} (Pending)"

puts "\n👤 Creating Self-Employed..."

# Approved Self-Employed
approved_self = SelfEmployed.create!(
  email: 'freelancer@email.com',
  password: 'Password123!',
  password_confirmation: 'Password123!',
  full_name: 'Alice Cooper',
  national_id: 'NAT-MS-001',
  phone: '664-491-9999',
  business_type: 'Consulting',
  business_description: 'Business consulting services',
  country: 'Montserrat',
  approval_status: :approved,
  approved_by: labour_admin,
  approved_at: Time.current
)
puts "✓ #{approved_self.email} (Approved)"

# Pending Self-Employed
pending_self = SelfEmployed.create!(
  email: 'newfreelance@email.com',
  password: 'Password123!',
  password_confirmation: 'Password123!',
  full_name: 'Tom Anderson',
  national_id: 'NAT-MS-002',
  phone: '664-491-8888',
  business_type: 'Design',
  business_description: 'Graphic design services',
  country: 'Montserrat',
  approval_status: :pending
)
puts "✓ #{pending_self.email} (Pending)"

puts "\n" + "=" * 50
puts "✅ Seeding complete!"
puts ""
puts "📊 Statistics:"
puts "  Departments: #{Department.count}"
puts "  Admins: #{Admin.count}"
puts "  Employers: #{Employer.count}"
puts "  Self-Employed: #{SelfEmployed.count}"
puts "  Total Users: #{User.count}"
puts ""
puts "📋 LOGIN CREDENTIALS"
puts "=" * 50
puts "Super Admin:       admin@labour.gov.ms / Password123!"
puts "Labour Admin:      labour.admin@labour.gov.ms / Password123!"
puts "Labour Editor:     labour.editor@labour.gov.ms / Password123!"
puts "Labour Viewer:     labour.viewer@labour.gov.ms / Password123!"
puts "Immigration:       immigration@gov.ms / Password123!"
puts "Police:            police@gov.ms / Password123!"
puts "Inland Revenue:    ird@gov.ms / Password123!"
puts "Social Security:   socialsecurity@gov.ms / Password123!"
puts "Employer (✓):      acme@company.com / Password123!"
puts "Employer (⏳):     newco@company.com / Password123!"
puts "Self-Employed (✓): freelancer@email.com / Password123!"
puts "Self-Employed (⏳): newfreelance@email.com / Password123!"
puts "=" * 50