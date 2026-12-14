# The entry of the error demo: two links to a page that raises in its
# render (ErrorDemoRaiseComponent), and a link to a page where only a
# part raises (ErrorBoundaryDemoComponent). This page itself does not
# raise.
#
# What the demo shows: the router rescues an exception of the first
# render or the mount of a page. It puts its error page at `outlet` of
# AppLayoutComponent, so the top bar stays and the other pages are one
# click away. The error also goes to the console of the browser
# (console.error):
#
#   [Funicular] ErrorDemoRaiseComponent (render) raised RuntimeError: ...
#
# The error page here is the default one, Funicular::ErrorPage. In
# development it shows the exception and a Retry button. In production
# it shows only "Something went wrong." and a Reload button. An
# application sets its own component with `router.error_page(MyErrorPage)`
# in initializer.rb.
class ErrorDemoComponent < Funicular::Component
  styles do
    container "min-h-full bg-gray-100 py-8"
    card "max-w-2xl mx-auto bg-white rounded-lg shadow-md p-8 space-y-4"
    title "text-2xl font-bold text-gray-800"
    text "text-gray-700"
    links "flex gap-4"
    raise_link "px-4 py-2 bg-red-600 text-white rounded-md hover:bg-red-700"
    boundary_link "px-4 py-2 bg-blue-600 text-white rounded-md hover:bg-blue-700"
  end

  def component_mounted
    # Each visit of this page arms the "once" case again.
    ErrorDemoRaiseComponent.armed = true
  end

  def render
    div(class: styles.container) do
      div(class: styles.card) do
        h1(class: styles.title) { "Error demo" }
        p(class: styles.text) do
          "Each link opens a page that raises in its render. The router shows its error page in place of that page, and the top bar stays."
        end
        p(class: styles.text) do
          "\"Raise once\" raises in the first render only: the Retry button of the error page mounts the page again, and it shows. \"Raise always\" raises in every render: Retry comes back to the error page."
        end
        div(class: styles.links) do
          link_to routes.error_demo_raise_path("once"), navigate: true, class: styles.raise_link do
            span { "Raise once" }
          end
          link_to routes.error_demo_raise_path("always"), navigate: true, class: styles.raise_link do
            span { "Raise always" }
          end
        end
        p(class: styles.text) do
          "\"Error boundary\" opens a page where only a part raises: a Funicular::ErrorBoundary shows a fallback in the place of that part, and the page stays."
        end
        div(class: styles.links) do
          link_to routes.error_demo_boundary_path, navigate: true, class: styles.boundary_link do
            span { "Error boundary" }
          end
          # A plain link: the browser asks the server for the page, and
          # the server renders it (see ErrorSsrDemoComponent).
          a(href: "/error_demo/ssr", class: styles.boundary_link) { "Error boundary on the server" }
        end
      end
    end
  end
end
