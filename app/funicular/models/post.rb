class Post < Funicular::Model
  # Attributes and endpoints come from the server schema (load_schema):
  # the endpoints are derived from `resources :posts` in routes.rb.
  #
  # Replica (the default storage): every fetched post lands in the
  # browser's SQLite replica. The index summary (excerpt) and the show
  # detail (body) merge into one row, and a fetch whose ETag still
  # matches is answered from that row on a 304.
  has_many :comments
end
