# The client models declare no associations: app/funicular/models/post.rb
# and comment.rb are empty classes. The schema the server sends carries
# Comment's belongs_to :post (derived from the ActiveRecord reflection),
# and load_schema defines both directions from it.
#
# A client test stubs its schemas by hand, so the associations exist
# here only because the stub lists them. The stubs below are the shapes
# GET /api/schema/post and /api/schema/comment answer with, endpoints
# included: every test file shares one VM, and a later test must not
# find Post or Comment without endpoints.
class ModelAssociationTest < Funicular::Testing::DOMTest
  def setup
    super
    # Associations read the local database; nothing derives without it.
    @local_database_was = Funicular::DB.local_database_enabled?
    Funicular::DB.__set_local_database_enabled(true)
    Post.load_schema(
      "attributes" => {
        "id" => { "type" => "integer", "readonly" => true },
        "title" => { "type" => "string", "readonly" => true }
      },
      "endpoints" => {
        "all" => { "method" => "GET", "path" => "/posts" },
        "find" => { "method" => "GET", "path" => "/posts/:id" }
      },
      "associations" => {}
    )
    Comment.load_schema(
      "attributes" => {
        "id" => { "type" => "integer", "readonly" => true },
        "post_id" => { "type" => "integer", "readonly" => false },
        "body" => { "type" => "string", "readonly" => false }
      },
      "endpoints" => {
        "all" => { "method" => "GET", "path" => "/posts/:post_id/comments" },
        "create" => { "method" => "POST", "path" => "/posts/:post_id/comments" }
      },
      "associations" => {
        "post" => { "kind" => "belongs_to", "class_name" => "Post", "foreign_key" => "post_id" }
      }
    )
  end

  def teardown
    Funicular::DB.__set_local_database_enabled(@local_database_was)
    super
  end

  def test_comment_post_and_post_comments_are_derived
    assert_equal true, Comment.instance_methods.include?(:post)
    assert_equal true, Post.instance_methods.include?(:comments)
  end

  def test_the_unexposed_user_association_is_absent
    assert_equal false, Comment.instance_methods.include?(:user)
  end
end
