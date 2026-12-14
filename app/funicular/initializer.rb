puts "Funicular Chat App initializing..."

# Configure debug highlighter color
Funicular.debug_color = "pink"  # Options: "green", "yellow", "pink", "cyan", or nil to disable

# Mount JavaScript helpers
Funicular::FileUpload.mount

# Message drafts live in the local database now (models/draft.rb,
# storage :local): no store to initialize -- Funicular.start boots the
# database (migrations, snapshot restore, writer election) before
# anything mounts.

# Load all model schemas before starting the app
Funicular.load_schemas({ User => "user", Session => "session", Channel => "channel", Post => "post", Comment => "comment" }) do
  # Start the application after all schemas are loaded
  Funicular.start(container: 'app') do |router|
    # Public, server-rendered tech blog (SSR + hydration demo).
    router.get('/blog', to: BlogIndexComponent, as: 'blog')
    router.get('/blog/:id', to: BlogPostComponent, as: 'blog_post', constraints: { id: /\d+/ })
    # A server-rendered page with an ErrorBoundary (see
    # ErrorSsrDemoComponent). Outside the layout block, as the blog: the
    # server renders a page without its layouts.
    router.get('/error_demo/ssr', to: ErrorSsrDemoComponent, as: 'error_demo_ssr')
    router.get('/login', to: LoginComponent, as: 'login')
    # Signed-in screens share AppLayoutComponent (top bar + outlet). The
    # layout stays mounted while navigating between these routes.
    router.layout(AppLayoutComponent) do
      router.get('/chat/:channel_id', to: ChatComponent, as: 'chat_channel', constraints: { channel_id: /\d+/ })
      router.get('/chat', to: ChatComponent, as: 'chat')
      router.get('/settings', to: SettingsComponent, as: 'settings')
      # A page that raises on purpose: the router shows its error page at
      # the outlet of the layout (see ErrorDemoComponent).
      router.get('/error_demo', to: ErrorDemoComponent, as: 'error_demo')
      # A part of a page that raises: an ErrorBoundary shows a fallback
      # in its place, and the page stays (see ErrorBoundaryDemoComponent).
      router.get('/error_demo/boundary', to: ErrorBoundaryDemoComponent, as: 'error_demo_boundary')
      router.get('/error_demo/:mode', to: ErrorDemoRaiseComponent, as: 'error_demo_raise',
                 constraints: { mode: /once|always/ })
    end
    router.delete('/messages/:id', to: MessageComponent, as: 'message', constraints: { id: /\d+/ })
    # A path that no route matches, such as /error_dem. Outside the layout
    # block: the page shows without the top bar and without a sign-in.
    router.not_found(NotFoundComponent)
    router.set_default('/login')
  end
end
