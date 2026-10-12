class Comment < Funicular::Model
  # Everything comes from the server schema (load_schema).
  # The routes nest comments under posts, so the endpoints read
  # /posts/:post_id/comments and Comment.all(post_id: 3) or
  # Comment.create(post_id: 3, body: "...") fill the :post_id segment.
  #
  # comment.post is derived too: app/models/comment.rb says
  # belongs_to :post, and post_id is an exposed attribute. belongs_to
  # :user does not travel, because user_id is not exposed.
  #
  # Replica: comments are their own resource, so they mirror row by row
  # and post.comments is a local query.
end
