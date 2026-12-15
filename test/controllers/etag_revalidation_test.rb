require "test_helper"

# The client-side replica trusts a 304: it keeps the rows that it holds.
# So the ETag of a collection must change with every change of the
# response, and a deleted row is the case that the replica depends on.
class EtagRevalidationTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(username: "alice", password: "password")
    @post = Post.create!(title: "Hello", body: "Body", author_name: "alice", published_at: Time.current)
  end

  def log_in
    post login_url, params: { username: @user.username, password: "password" }
  end

  def etag_of(url)
    get url
    assert_response :success
    etag = response.headers["ETag"]
    assert etag.present?
    etag
  end

  def assert_modified(url, etag)
    get url, headers: { "If-None-Match" => etag }
    assert_response :success
  end

  test "comments: the ETag changes when a comment is deleted" do
    first = @post.comments.create!(body: "first", user: @user)
    @post.comments.create!(body: "second", user: @user)
    etag = etag_of(post_comments_url(@post))

    first.destroy!
    assert_modified post_comments_url(@post), etag
    assert_equal ["second"], response.parsed_body.map { |c| c["body"] }
  end

  test "comments: the ETag changes when the newest comment is deleted" do
    @post.comments.create!(body: "first", user: @user)
    newest = @post.comments.create!(body: "second", user: @user)
    etag = etag_of(post_comments_url(@post))

    newest.destroy!
    assert_modified post_comments_url(@post), etag
  end

  test "comments: the ETag changes when the last comment is deleted" do
    only = @post.comments.create!(body: "only", user: @user)
    etag = etag_of(post_comments_url(@post))

    only.destroy!
    assert_modified post_comments_url(@post), etag
    assert_equal [], response.parsed_body
  end

  test "comments: the ETag changes when a comment replaces a deleted one" do
    first = @post.comments.create!(body: "first", user: @user)
    etag = etag_of(post_comments_url(@post))

    first.destroy!
    @post.comments.create!(body: "replacement", user: @user)
    assert_modified post_comments_url(@post), etag
  end

  test "comments: the ETag changes when the author changes the display name" do
    @post.comments.create!(body: "first", user: @user)
    etag = etag_of(post_comments_url(@post))

    @user.update!(display_name: "Alice Renamed")
    assert_modified post_comments_url(@post), etag
    assert_equal "Alice Renamed", response.parsed_body[0]["author_name"]
  end

  test "posts: the ETag changes when a post is deleted" do
    other = Post.create!(title: "Other", body: "Body", author_name: "alice", published_at: 1.day.ago)
    etag = etag_of(posts_url)

    other.destroy!
    assert_modified posts_url, etag
    assert_equal ["Hello"], response.parsed_body.map { |p| p["title"] }
  end

  test "posts: the ETag changes when a post is unpublished" do
    other = Post.create!(title: "Other", body: "Body", author_name: "alice", published_at: 1.day.ago)
    etag = etag_of(posts_url)

    other.update_columns(published_at: nil)
    assert_modified posts_url, etag
  end

  test "posts: a deleted post answers 404 to a conditional GET" do
    etag = etag_of(post_url(@post))

    @post.destroy!
    get post_url(@post), headers: { "If-None-Match" => etag }
    assert_response :not_found
  end

  test "channels: the index answers 304 without stale?, and 200 after a delete" do
    log_in
    Channel.create!(name: "general", description: "General chat")
    random = Channel.create!(name: "random", description: "Off topic")
    etag = etag_of(channels_url)

    get channels_url, headers: { "If-None-Match" => etag }
    assert_response :not_modified

    random.destroy!
    assert_modified channels_url, etag
    assert_equal ["general"], response.parsed_body.map { |c| c["name"] }
  end
end
