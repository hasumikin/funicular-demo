require "test_helper"

class PostsControllerTest < ActionDispatch::IntegrationTest
  def create_post(title: "Hello", body: "First paragraph\n\nSecond paragraph")
    Post.create!(title: title, body: body, author_name: "alice", published_at: Time.current)
  end

  test "index answers a matching If-None-Match with 304" do
    create_post

    get posts_url
    assert_response :success
    etag = response.headers["ETag"]
    assert etag.present?
    assert_equal "First paragraph", response.parsed_body[0]["excerpt"]

    get posts_url, headers: { "If-None-Match" => etag }
    assert_response :not_modified
    assert_empty response.body
  end

  test "index ETag changes when a post changes" do
    post = create_post

    get posts_url
    etag = response.headers["ETag"]

    post.update!(title: "Edited")
    get posts_url, headers: { "If-None-Match" => etag }
    assert_response :success
    assert_equal "Edited", response.parsed_body[0]["title"]
  end

  test "show answers a matching If-None-Match with 304 and omits comments" do
    post = create_post

    get post_url(post)
    assert_response :success
    assert_equal "First paragraph\n\nSecond paragraph", response.parsed_body["body"]
    assert_nil response.parsed_body["comments"]

    get post_url(post), headers: { "If-None-Match" => response.headers["ETag"] }
    assert_response :not_modified
  end

  test "schema derives the endpoints from the routes" do
    get api_schema_post_url
    assert_response :success
    endpoints = response.parsed_body["endpoints"]
    assert_equal({ "method" => "GET", "path" => "/posts" }, endpoints["all"])
    assert_equal({ "method" => "GET", "path" => "/posts/:id" }, endpoints["find"])
    assert_equal %w[all find], endpoints.keys.sort
  end
end
