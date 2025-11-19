# db/migrate/XXXXXX_create_departments.rb
class CreateDepartments < ActiveRecord::Migration[8.0]
  def change
    create_table :departments do |t|
      t.string :name, null: false
      t.string :code, null: false, index: { unique: true }
      t.text :description
      t.integer :status, default: 0, null: false
      t.string :contact_email
      t.string :contact_phone
      
      # Flexible metadata
      t.jsonb :metadata, default: {}
      
      t.timestamps
    end
    
    add_index :departments, :name
    add_index :departments, :status
  end
end