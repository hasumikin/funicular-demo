class Comment < Funicular::Model
  # Attributes and endpoints come from the server schema (load_schema).
  # The routes nest comments under posts, so the endpoints read
  # /posts/:post_id/comments and Comment.all(post_id: 3) or
  # Comment.create(post_id: 3, body: "...") fill the :post_id segment.
  #
  # Replica: comments are their own resource now, so they mirror row by
  # row and post.comments is a local query.
  belongs_to :post
end
