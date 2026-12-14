# The page for a path that no route matches (`router.not_found` in
# initializer.rb). The router gives it the prop `location`: the path with
# its query.
#
# Without `router.not_found` the router shows Funicular::NotFoundPage:
# the path and the list of the routes in development, "Page not found."
# in production. The console of the browser gets one line in both cases:
#
#   [Funicular] No route matches /error_dem
#
# This page is outside the layout block, so it shows without the top bar
# and without a sign-in: AppLayoutComponent sends a visitor who is not
# signed in to /login.
class NotFoundComponent < Funicular::Component
  styles do
    container "min-h-screen bg-gray-100 py-16"
    card "max-w-xl mx-auto bg-white rounded-lg shadow-md p-8 space-y-4"
    title "text-2xl font-bold text-gray-800"
    path "font-mono text-sm text-gray-600 break-all"
    text "text-gray-700"
    links "flex gap-4"
    link "px-4 py-2 bg-blue-600 text-white rounded-md hover:bg-blue-700"
  end

  def render
    div(class: styles.container) do
      div(class: styles.card) do
        h1(class: styles.title) { "Page not found" }
        p(class: styles.path) { props[:location].to_s }
        p(class: styles.text) { "This application has no page at this address." }
        div(class: styles.links) do
          link_to routes.chat_path, navigate: true, class: styles.link do
            span { "Chat" }
          end
          link_to routes.blog_path, navigate: true, class: styles.link do
            span { "Blog" }
          end
        end
      end
    end
  end
end
