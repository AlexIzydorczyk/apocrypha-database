Rails.application.routes.draw do
	devise_for :users
  # Pages that never worked (leftover scaffolding) are left out of the routes below; records are
  # created from the editor menu / grids and edited on their edit pages or in the grids.
  resources :users, only: %i[index create update]

	root to: "application#about"

  get 'new_title_or_apocryphon', to: 'apocrypha#form_container'
  get 'about', to: 'application#about'
  get 'how_to_use', to: 'application#how_to_use'
  get 'contact', to: 'application#contact'
  get 'research', to: 'application#research'
  get 'editor_menu', to: 'application#index'
  get 'database_map', to: 'database_map#show'

  # Read-only database access for Claude (see McpController)
  match 'mcp', to: 'mcp#handle', via: %i[get post delete]

  resources :mailers, only: [] do
    collection do
      post :send_feedback
    end
  end

  resources :person_references, except: %i[new edit]
  resources :modern_source_references
  resources :source_urls
  resources :modern_sources, path: "bibliography", except: %i[new] do
    collection do
      post :create_from_booklist
      post :create_from_text
      post :create_from_manuscript
    end
  end
  resources :sections, path: "master"
  resources :sections
  resources :booklist_references, only: %i[create update destroy]
  resources :booklists, except: %i[new]
  resources :text_urls
  resources :texts, except: %i[new]
  resources :contents do
    collection do
      put :sort
      post :move_to_booklet
    end
  end
  resources :titles do
    put :make_apocryphal
    collection do
      post :create_from_content
    end
  end
  resources :apocrypha, except: %i[new] do
    put :make_non_apocryphal
    collection do
      post :create_from_booklist
    end
  end
  resources :ownerships do
    collection do
      put :sort
    end
  end
  resources :people, except: %i[show]
  resources :booklets, except: %i[new show] do
    collection do
      put :sort
      post :create_from_booklist
    end
    resources :contents do
      resources :texts, except: %i[new]
    end
  end
  resources :manuscripts do
    post :revert_known_composition
    post :set_known_composition
    collection do
      post :create_from_booklist
    end
    resources :booklets, except: %i[show] do
      collection do
        post :create_from_booklist
      end
      resources :contents do
        collection do
          post :create_from_booklist
        end
        resources :texts, except: %i[new]
      end
    end
    resources :contents do
      resources :texts, except: %i[new]
    end
  end
  resources :language_references
  resources :institutional_affiliations
  resources :religious_orders
  resources :institutions
  resources :languages
  resources :locations
  resources :writing_systems
  resources :change_logs
  resources :booklist_sections, except: %i[new edit]
  resources :user_grid_states, only: :destroy do
    patch :set_default
    collection do
      put :save
      put :sort
      get :get
    end
  end
  resources :manuscript_booklists, except: %i[new]

end
