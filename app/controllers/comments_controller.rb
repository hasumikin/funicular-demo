class CommentsController < ApplicationController
  skip_before_action :verify_authenticity_token, only: [:create]
  before_action :require_login, only: [:create]
  before_action :set_post

  # GET /posts/:post_id/comments -- public, like the post itself. The
  # relation's ETag changes with any comment's updated_at or the count.
  #
  # The ETag must cover everything that the response holds: the client
  # keeps its replica rows on a 304. The JSON carries the display name
  # of each author, so the authors are a part of the ETag too.
  def index
    comments = @post.comments.includes(:user).order(:created_at)
    authors = User.where(id: @post.comments.select(:user_id))
    render json: comments.map { |c| comment_json(c) } if stale?(etag: [comments, authors])
  end

  # POST /posts/:post_id/comments. A failed validation renders
  # ActiveModel's errors as-is: the client-side Comment model turns the
  # { attribute => [messages] } body into its own `errors`.
  def create
    comment = @post.comments.build(body: params[:body], user: current_user)

    if comment.save
      render json: comment_json(comment), status: :created
    else
      render json: { errors: comment.errors }, status: :unprocessable_content
    end
  end

  private

  def set_post
    @post = Post.find(params[:post_id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: "Post not found" }, status: :not_found
  end

  def comment_json(comment)
    {
      id: comment.id,
      post_id: comment.post_id,
      body: comment.body,
      author_name: comment.user.display_name,
      created_at: comment.created_at.iso8601
    }
  end
end
