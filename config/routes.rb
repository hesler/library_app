Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  resources :books, only: %i[index show create destroy] do
    member do
      post :borrow
      post :return, action: :return_book
    end
  end
  resources :readers, only: %i[index show create]

  # Targets of config.exceptions_app: Rails re-dispatches failed requests to /<status>.
  match "/:status", to: "errors#show", via: :all, constraints: { status: /\d{3}/ }

  # Defines the root path route ("/")
  # root "posts#index"
end
