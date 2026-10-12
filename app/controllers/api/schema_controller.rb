class Api::SchemaController < ApplicationController
  # Each action publishes one client model's schema: the attribute
  # allowlist (with the ActiveRecord validations inlined by
  # Funicular::Schema.build) and the endpoint table. Endpoints are NOT
  # written here: Schema.build derives them from config/routes.rb by
  # convention -- `resources :posts` gives posts#index as "all" and
  # posts#show as "find" -- the way ActiveRecord derives a table from a
  # class. See `bin/rails routes` for the source of truth.

  def user
    # Only the attributes declared here are introspected (allowlist);
    # `except` drops kinds we don't want on the client; uniqueness is
    # database-only and is skipped automatically. Routes: users#show,
    # users#update, plus the member actions "avatar" and "update_avatar".
    render json: Funicular::Schema.build(
      User,
      attributes: {
        "id" => { type: "integer", readonly: true },
        "username" => { type: "string", readonly: true },
        "display_name" => { type: "string", readonly: false },
        "birthday" => { type: "string", readonly: false },
        "has_avatar" => { type: "boolean", readonly: true }
      },
      except: { username: [:format] }
    )
  end

  # Not named "session": an action called session would shadow
  # ActionController#session, and any code reading the Rails session
  # through the accessor would invoke the action instead. (Funicular
  # itself reads request.session and survives the shadowing, but the
  # accessor is a Rails-wide surface -- do not sit an action on it.)
  #
  # No ActiveModel class behind this schema, so the controller is named
  # explicitly. The plain routes (`post "login", to: "sessions#create"`)
  # derive like any other; "current" is an alias for sessions#show that
  # Session.current_user calls by name.
  def session_schema
    render json: Funicular::Schema.build(
      nil,
      attributes: {
        "username" => { type: "string", readonly: false },
        "password" => { type: "string", readonly: false }
      },
      controller: "sessions",
      endpoints: { "current" => "sessions#show" }
    )
  end

  def channel
    render json: Funicular::Schema.build(
      Channel,
      attributes: {
        "id" => { type: "integer", readonly: true },
        "name" => { type: "string", readonly: true },
        "description" => { type: "string", readonly: true }
      }
    )
  end

  # The index sends a summary (excerpt, no body) and show the detail
  # (body, no excerpt); both representations merge into the one replica
  # row on the client.
  def post
    render json: Funicular::Schema.build(
      Post,
      attributes: {
        "id" => { type: "integer", readonly: true },
        "title" => { type: "string", readonly: true },
        "body" => { type: "string", readonly: true },
        "author_name" => { type: "string", readonly: true },
        "published_at" => { type: "string", readonly: true },
        "excerpt" => { type: "string", readonly: true }
      }
    )
  end

  # Nested under posts: comments#index and comments#create derive as
  # /posts/:post_id/comments, and the client fills :post_id from the
  # post_id attribute. Because post_id is exposed, the model's
  # belongs_to :post travels with the schema as well; belongs_to :user
  # does not (user_id is not in this list).
  def comment
    render json: Funicular::Schema.build(
      Comment,
      attributes: {
        "id" => { type: "integer", readonly: true },
        "post_id" => { type: "integer", readonly: false },
        "body" => { type: "string", readonly: false },
        "author_name" => { type: "string", readonly: true },
        "created_at" => { type: "string", readonly: true }
      }
    )
  end
end
