class Post < Funicular::Model
  # Everything comes from the server schema (load_schema): the attributes,
  # the endpoints (derived from `resources :posts` in routes.rb), and the
  # association post.comments (the inverse of Comment's belongs_to :post
  # on the Rails side).
  #
  # Replica (the default storage): every fetched post lands in the
  # browser's SQLite replica. The index summary (excerpt) and the show
  # detail (body) merge into one row, and a fetch whose ETag still
  # matches is answered from that row on a 304.
end
