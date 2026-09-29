Rails.application.routes.draw do
  root "home#index"

  post "login", to: "sessions#create"
  delete "logout", to: "sessions#destroy"
  get "current_user", to: "sessions#show"

  resources :channels, only: [:index, :show]
  resources :messages, only: [:destroy]
  # Comments live under their post: the client-side Comment model reads
  # /posts/:post_id/comments off these routes (Funicular::Schema).
  resources :posts, only: [:index, :show] do
    resources :comments, only: [:index, :create]
  end
  resources :users, only: [:show, :update] do
    member do
      get :avatar
      patch :avatar, action: :update_avatar
    end
  end

  namespace :api do
    get "schema/user", to: "schema#user"
    get "schema/session", to: "schema#session_schema"
    get "schema/channel", to: "schema#channel"
    get "schema/post", to: "schema#post"
    get "schema/comment", to: "schema#comment"
  end

  get "up" => "rails/health#show", as: :rails_health_check

  get '*path', to: 'home#index', constraints: ->(req) do
    !req.xhr? && req.format.html?
  end
end
