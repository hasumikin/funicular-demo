require "test_helper"

class CommentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @post = Post.create!(title: "Hello", body: "Body", author_name: "alice", published_at: Time.current)
    @user = User.create!(username: "alice", password: "password")
  end

  def log_in
    post login_url, params: { username: @user.username, password: "password" }
  end

  test "index lists the post's comments under the nested route" do
    @post.comments.create!(body: "first", user: @user)

    get post_comments_url(@post)
    assert_response :success
    comment = response.parsed_body[0]
    assert_equal "first", comment["body"]
    assert_equal @post.id, comment["post_id"]
    assert_equal "alice", comment["author_name"]

    get post_comments_url(@post), headers: { "If-None-Match" => response.headers["ETag"] }
    assert_response :not_modified
  end

  test "create renders the comment with its post_id" do
    log_in
    post post_comments_url(@post), params: { body: "nice" }
    assert_response :created
    assert_equal @post.id, response.parsed_body["post_id"]
    assert_equal 1, @post.comments.count
  end

  test "a failed validation renders ActiveModel errors per attribute" do
    log_in
    post post_comments_url(@post), params: { body: "" }
    assert_response :unprocessable_content
    assert_equal({ "body" => ["can't be blank"] }, response.parsed_body["errors"])

    post post_comments_url(@post), params: { body: "HELLO THERE" }
    assert_response :unprocessable_content
    assert_equal({ "body" => ["must not be all caps"] }, response.parsed_body["errors"])
  end

  test "create requires a login" do
    post post_comments_url(@post), params: { body: "nice" }
    assert_response :unauthorized
  end

  test "schema derives the nested endpoints and the session alias" do
    get api_schema_comment_url
    endpoints = response.parsed_body["endpoints"]
    assert_equal({ "method" => "GET", "path" => "/posts/:post_id/comments" }, endpoints["all"])
    assert_equal({ "method" => "POST", "path" => "/posts/:post_id/comments" }, endpoints["create"])

    get api_schema_session_url
    endpoints = response.parsed_body["endpoints"]
    assert_equal({ "method" => "POST", "path" => "/login" }, endpoints["create"])
    assert_equal({ "method" => "DELETE", "path" => "/logout" }, endpoints["destroy"])
    assert_equal({ "method" => "GET", "path" => "/current_user" }, endpoints["current"])
  end

  test "schema derives belongs_to :post but not the unexposed belongs_to :user" do
    get api_schema_comment_url
    assert_equal(
      { "post" => { "kind" => "belongs_to", "class_name" => "Post", "foreign_key" => "post_id" } },
      response.parsed_body["associations"]
    )

    get api_schema_post_url
    assert_equal({}, response.parsed_body["associations"])
  end
end
