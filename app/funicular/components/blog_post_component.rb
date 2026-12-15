class BlogPostComponent < Funicular::Component
  styles do
    container "min-h-screen bg-gray-50 py-10"
    inner "max-w-2xl mx-auto px-4"
    back "mb-6 text-sm flex gap-4"
    back_link "text-blue-600 hover:underline"
    article_box "bg-white rounded-lg shadow p-6"
    title "text-3xl font-bold text-gray-800"
    meta "text-gray-400 text-sm mt-2 mb-6"
    body "text-gray-800 leading-relaxed whitespace-pre-line"
    comments_section "mt-10"
    comments_title "text-xl font-semibold text-gray-800 mb-4"
    comments_list "space-y-3"
    comment "bg-white rounded-lg shadow-sm p-4"
    comment_meta "text-gray-400 text-xs mb-1"
    comment_body "text-gray-700 text-sm"
    no_comments "text-gray-500 text-sm"
    form_box "mt-6 bg-white rounded-lg shadow p-4"
    form_title "text-sm font-semibold text-gray-700 mb-2"
    textarea "w-full px-3 py-2 border border-gray-300 rounded-md focus:outline-none focus:ring-2 focus:ring-blue-500"
    submit "mt-2 px-5 py-2 rounded-md bg-blue-600 text-white font-semibold hover:bg-blue-700"
    submit_disabled "mt-2 px-5 py-2 rounded-md bg-blue-600 text-white font-semibold opacity-50 cursor-not-allowed"
    login_prompt "mt-6 text-sm text-gray-600"
    login_link "text-blue-600 hover:underline"
    missing "text-gray-500"
    error "mt-2 text-sm text-red-600"
  end

  def initialize(params = {})
    super
    @post_id = params[:id]
  end

  def initialize_state
    { post: nil, comments: [], current_user: nil, comment: { body: "" }, errors: {}, interactive: false, submitting: false }
  end

  def component_mounted
    puts "BlogPostComponent mounted: comment form is ready"
    patch(interactive: true)

    # The comment list is a live view of the replica: any change to the
    # comments table (a fetch landing, a comment created) re-reads it.
    # The rows a server-rendered page arrived with are absorbed first
    # (the post too: the list is read through post.comments), so the
    # list never flashes empty while the fetch is in flight.
    #
    # The server rendered every comment of the post, so the rows are the
    # response of Comment.all(post_id:): a comment that the replica still
    # holds and the server deleted leaves here. On client-side navigation
    # state[:comments] is only the initial empty Array, not a response,
    # so nothing is absorbed and the replica rows stay for the first paint.
    if state[:post]
      Post.absorb([state[:post]])
      Comment.absorb(state[:comments], post_id: post_id)
    end
    @comments_subscription = Comment.on_change { show_local_comments }

    # When the server injected the post (SSR + hydration) we trust its
    # state, including who the viewer is. Only fetch on pure client-side
    # navigation.
    if state[:post].nil?
      Post.find(@post_id) do |post, error|
        unless error
          patch(post: post_to_h(post))
          # The comments may have landed before the post did.
          show_local_comments
        end
      end
      Session.current_user do |user, error|
        patch(current_user: error ? nil : user_to_h(user))
      end
    end

    # Revalidate: after the first visit this is a conditional GET, and a
    # 304 leaves the replica (and this list) untouched.
    Comment.all(post_id: post_id) do |_comments, error|
      puts "[demo] Comment.all failed: #{error}" if error
    end
  end

  def component_will_unmount
    Comment.off_change(@comments_subscription) if @comments_subscription
  end

  def handle_submit(event)
    event.preventDefault

    textarea = @refs[:comment_body]
    body = textarea ? textarea[:value].to_s.strip : state[:comment][:body].to_s.strip

    patch(submitting: true, errors: {})

    # POST /posts/:post_id/comments; on success the server's row is
    # written through to the replica and show_local_comments picks it up.
    # A 422 arrives as Funicular::Model::Errors, per attribute, exactly
    # like a client-side validation failure would.
    Comment.create(post_id: post_id, body: body) do |comment, error|
      if error
        messages = error.respond_to?(:messages) ? error.messages : { body: [error.to_s] }
        patch(errors: messages, submitting: false)
      else
        form = event[:target]
        form.reset if form
        textarea[:value] = "" if textarea
        patch(comment: { body: "" }, errors: {}, submitting: false)
      end
    end
  end

  # post.comments is declared nowhere in app/funicular. It derives from
  # `belongs_to :post` in app/models/comment.rb, carried by the schema.
  def show_local_comments
    post = Post.local.find_by(id: post_id)
    return unless post # the post itself has not landed yet
    rows = post.comments.order(:created_at).to_a.map { |c| comment_to_h(c) }
    patch(comments: rows)
  end

  def post_id
    state[:post] ? state[:post]["id"] : @post_id.to_i
  end

  def error_messages(field)
    messages = state[:errors][field] || state[:errors][field.to_s]
    return nil if messages.nil?
    messages.is_a?(Array) ? messages.join(", ") : messages.to_s
  end

  def render
    div(class: styles.container) do
      div(class: styles.inner) do
        div(class: styles.back) do
          link_to "/blog", navigate: true, class: styles.back_link do
            span { "All posts" }
          end
          link_to "/chat", navigate: true, class: styles.back_link do
            span { "Back to chat" }
          end
        end

        if state[:post].nil?
          p(class: styles.missing) { "Loading post..." }
        else
          article(class: styles.article_box) do
            h1(class: styles.title) { state[:post]["title"] }
            div(class: styles.meta) { "#{state[:post]["author_name"]} - #{format_date(state[:post]["published_at"])}" }
            div(class: styles.body) { state[:post]["body"] }
          end

          section(class: styles.comments_section) do
            h2(class: styles.comments_title) { "Comments (#{state[:comments].size})" }

            if state[:comments].empty?
              p(class: styles.no_comments) { "No comments yet." }
            else
              div(class: styles.comments_list) do
                state[:comments].each do |comment|
                  div(class: styles.comment, key: comment["id"]) do
                    div(class: styles.comment_meta) { "#{comment["author_name"]} - #{format_date(comment["created_at"])}" }
                    div(class: styles.comment_body) { comment["body"] }
                  end
                end
              end
            end

            if state[:current_user]
              div(class: styles.form_box) do
                div(class: styles.form_title) { "Comment as #{state[:current_user]["display_name"]}" }
                if state[:interactive]
                  form(onsubmit: ->(event) { handle_submit(event) }, key: :comment_form_ready) do
                    textarea(
                      ref: :comment_body,
                      class: styles.textarea,
                      rows: 3,
                      placeholder: "Share your thoughts...",
                      disabled: state[:submitting]
                    )
                    if error_messages(:body)
                      p(class: styles.error) { "Body #{error_messages(:body)}" }
                    end
                    button(
                      type: "submit",
                      class: state[:submitting] ? styles.submit_disabled : styles.submit,
                      disabled: state[:submitting]
                    ) do
                      span { state[:submitting] ? "Posting..." : "Post comment" }
                    end
                  end
                else
                  div(key: :comment_form_pending) do
                    textarea(
                      class: styles.textarea,
                      rows: 3,
                      placeholder: "Share your thoughts...",
                      disabled: true
                    )
                    button(type: "button", class: styles.submit_disabled, disabled: true) do
                      span { "Post comment" }
                    end
                  end
                end
              end
            else
              p(class: styles.login_prompt) do
                link_to "/login", navigate: true, class: styles.login_link do
                  span { "Log in to comment" }
                end
              end
            end
          end
        end
      end
    end
  end

  private

  # Convert Funicular::Model instances into the same string-keyed hash shapes
  # the server injects, so render reads them identically on both sides.
  def post_to_h(post)
    {
      "id" => post.id,
      "title" => post.title,
      "body" => post.body,
      "author_name" => post.author_name,
      "published_at" => post.published_at
    }
  end

  def comment_to_h(comment)
    {
      "id" => comment.id,
      "post_id" => comment.post_id,
      "body" => comment.body,
      "author_name" => comment.author_name,
      "created_at" => comment.created_at
    }
  end

  def user_to_h(user)
    { "id" => user.id, "display_name" => user.display_name }
  end

  def format_date(iso)
    iso.to_s.split("T").first
  end
end
