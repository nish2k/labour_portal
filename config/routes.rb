# config/routes.rb
Rails.application.routes.draw do
  get "pages/home"
  
  devise_for :users, controllers: {
    registrations: 'users/registrations',
    sessions: 'users/sessions'
  }
  
  devise_scope :user do
    get 'users/select_type', to: 'users/registrations#select_type', as: :select_registration_type
  end
  
  authenticated :user do
    root to: 'dashboard#index', as: :authenticated_root
  end
  
  root 'pages#home'
  
  # ========================================
  # UNIFIED DASHBOARD & WORK PERMITS
  # ========================================
  
  # Dashboard (unified for employer and self-employed)
  authenticated :user, ->(user) { user.is_a?(Employer) || user.is_a?(SelfEmployed) } do
    get 'dashboard', to: 'dashboard#index', as: :applicant_dashboard
  end
  
  # Work Permits (public verification + authenticated CRUD)
  resources :work_permits do
    collection do
      get :verify                       # PUBLIC - no authentication required
      get :select_type                  # AUTHENTICATED
      get :select_permit_for_renewal    # AUTHENTICATED
    end
    member do
      post :submit                      # AUTHENTICATED
      post :withdraw                    # AUTHENTICATED
    end
    resources :documents, only: [:create, :destroy], controller: 'work_permit_documents'
  end
  
  # ========================================
  # BACKWARD COMPATIBILITY REDIRECTS
  # Keep old URLs working by redirecting to new unified URLs
  # ========================================
  
  # Employer namespace redirects
  namespace :employer, path: 'employer' do
    get 'dashboard', to: redirect('/dashboard')
    
    resources :work_permits, only: [] do
      collection do
        get '', to: redirect('/work_permits')
        get 'new', to: redirect { |params, request| "/work_permits/new?#{request.query_string}" }
        get 'select_type', to: redirect('/work_permits/select_type')
        get 'select_permit_for_renewal', to: redirect('/work_permits/select_permit_for_renewal')
      end
      member do
        get '', to: redirect { |params, _| "/work_permits/#{params[:id]}" }
        get 'edit', to: redirect { |params, _| "/work_permits/#{params[:id]}/edit" }
        patch '', to: redirect { |params, _| "/work_permits/#{params[:id]}" }
        put '', to: redirect { |params, _| "/work_permits/#{params[:id]}" }
        delete '', to: redirect { |params, _| "/work_permits/#{params[:id]}" }
        post 'submit', to: redirect { |params, _| "/work_permits/#{params[:id]}/submit" }
        post 'withdraw', to: redirect { |params, _| "/work_permits/#{params[:id]}/withdraw" }
      end
      # Document redirects
      resources :documents, only: [] do
        collection do
          post '', to: redirect { |params, request| "/work_permits/#{request.params[:work_permit_id]}/documents" }
        end
        member do
          delete '', to: redirect { |params, request| "/work_permits/#{request.params[:work_permit_id]}/documents/#{params[:id]}" }
        end
      end
    end
  end
  
  # Self-Employed namespace redirects
  namespace :self_employed, path: 'self_employed' do
    get 'dashboard', to: redirect('/dashboard')
    
    resources :work_permits, only: [] do
      collection do
        get '', to: redirect('/work_permits')
        get 'new', to: redirect { |params, request| "/work_permits/new?#{request.query_string}" }
        get 'select_type', to: redirect('/work_permits/select_type')
        get 'select_permit_for_renewal', to: redirect('/work_permits/select_permit_for_renewal')
      end
      member do
        get '', to: redirect { |params, _| "/work_permits/#{params[:id]}" }
        get 'edit', to: redirect { |params, _| "/work_permits/#{params[:id]}/edit" }
        patch '', to: redirect { |params, _| "/work_permits/#{params[:id]}" }
        put '', to: redirect { |params, _| "/work_permits/#{params[:id]}" }
        delete '', to: redirect { |params, _| "/work_permits/#{params[:id]}" }
        post 'submit', to: redirect { |params, _| "/work_permits/#{params[:id]}/submit" }
        post 'withdraw', to: redirect { |params, _| "/work_permits/#{params[:id]}/withdraw" }
      end
      # Document redirects
      resources :documents, only: [] do
        collection do
          post '', to: redirect { |params, request| "/work_permits/#{request.params[:work_permit_id]}/documents" }
        end
        member do
          delete '', to: redirect { |params, request| "/work_permits/#{request.params[:work_permit_id]}/documents/#{params[:id]}" }
        end
      end
    end
  end
  
  # ========================================
  # ADMIN ROUTES (unchanged)
  # ========================================
  namespace :admin do
    get 'dashboard', to: 'dashboard#index'
    
    resources :employers do
      member do
        post :approve
        post :reject
        post :suspend
        post :activate
      end
    end
    
    resources :self_employeds do
      member do
        post :approve
        post :reject
        post :suspend
        post :activate
      end
    end
    
    resources :admins, only: [:index, :show, :new, :create, :edit, :update] do
      member do
        post :suspend
        post :activate
      end
      collection do
        get :role_options
      end
    end
    
    resources :departments, only: [:index, :show]
    
    # Work Permit Management (Labour Department)
    resources :work_permits, only: [:index, :show] do
      member do
        post :move_to_review
        post :send_to_departments
        post :give_final_approval
        post :reject
        get :card
        post :mark_collected
      end
    end
    
    # Department Approvals (Immigration, Police, IRD, Social Security)
    namespace :department do
      resources :work_permit_approvals, only: [:index, :show] do
        member do
          post :approve
          post :reject
        end
      end
    end
  end
end