class PostsController < ApplicationController
  # Public: the blog is readable without logging in.
  #
  # `stale?` turns the record (or relation) into an ETag and answers a
  # matching If-None-Match with 304 before any JSON is built. The
  # client-side Post model sends that header on every fetch after the
  # first and serves a 304 from its SQLite replica.

  def index
    posts = Post.published
    render json: posts.map { |post| post_summary(post) } if stale?(posts)
  end

  def show
    post = Post.find(params[:id])
    render json: post_detail(post) if stale?(post)
  rescue ActiveRecord::RecordNotFound
    render json: { error: "Post not found" }, status: :not_found
  end

  private

  def post_summary(post)
    {
      id: post.id,
      title: post.title,
      author_name: post.author_name,
      published_at: post.published_at&.iso8601,
      excerpt: post.body.to_s.split("\n\n").first.to_s
    }
  end

  # Comments are their own resource (GET /posts/:post_id/comments).
  def post_detail(post)
    {
      id: post.id,
      title: post.title,
      body: post.body,
      author_name: post.author_name,
      published_at: post.published_at&.iso8601
    }
  end
end
