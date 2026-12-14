# The server-rendered page of the error demo (/error_demo/ssr).
#
# HomeController renders this page on the server (Funicular::SSR.render),
# and the browser hydrates the markup, as for /blog. The route is outside
# the layout block: the server renders a page without its layouts.
#
# What the demo shows:
#
# 1. An ErrorBoundary works on the server. With ?broken=1 the widget
#    raises in its render. The HTML of the server has the fallback in the
#    place of the widget, and the other parts of the page are there. The
#    log of the server gets the exception:
#
#      [Funicular] ErrorSsrDemoWidget (render) raised RuntimeError: ...
#
#    The browser renders the same block, and the widget raises there too.
#    The hydrate fails, so the router drops the server markup and mounts
#    the page. The boundary shows the fallback again.
#
# 2. An ErrorBoundary works after a hydrate. Without the query, "Break
#    this widget" patches the widget, and the render of that patch
#    raises. The boundary shows the fallback.
#
# 3. A patch replaces a hydrated component. "Hide the details" puts a
#    paragraph in the place of ErrorSsrDemoDetails, a component that the
#    hydrate made.
#
# The links to this page are plain <a> elements, not `navigate: true`:
# the browser asks the server for the page, and the server renders it.
class ErrorSsrDemoComponent < Funicular::Component
  styles do
    container "min-h-screen bg-gray-100 py-8"
    card "max-w-2xl mx-auto bg-white rounded-lg shadow-md p-8 space-y-4"
    title "text-2xl font-bold text-gray-800"
    text "text-gray-700"
    meta "text-gray-500 text-sm"
    columns "grid grid-cols-2 gap-4"
    panel "border border-gray-300 rounded-md p-4 space-y-3"
    panel_title "font-bold text-gray-800"
    fallback "border border-red-300 bg-red-50 rounded-md p-4 space-y-3"
    fallback_title "font-bold text-red-800"
    fallback_text "font-mono text-sm text-red-700 break-all"
    button "px-4 py-2 bg-blue-600 text-white rounded-md hover:bg-blue-700 cursor-pointer"
    links "flex gap-4"
    link "text-blue-600 hover:underline"
  end

  def initialize_state
    # served_at comes from the server (HomeController). A page that the
    # browser alone renders has none.
    { served_at: nil, open: true }
  end

  def render
    div(class: styles.container) do
      div(class: styles.card) do
        h1(class: styles.title) { "Error boundary on the server" }
        p(class: styles.text) do
          "The server rendered this page, and the browser hydrated it. The widget on the left is in a Funicular::ErrorBoundary."
        end
        p(id: "ssr-demo-served-at", class: styles.meta) do
          state[:served_at] ? "Rendered on the server at #{state[:served_at]}" : "Rendered in the browser"
        end
        div(class: styles.columns) do
          component(Funicular::ErrorBoundary, fallback: widget_fallback) do
            component(ErrorSsrDemoWidget, broken: props[:broken] == "1")
          end
          div(class: styles.panel) do
            h2(class: styles.panel_title) { "A hydrated component" }
            if state[:open]
              component(ErrorSsrDemoDetails)
            else
              p(id: "ssr-demo-hidden", class: styles.text) { "The details are hidden." }
            end
            button(id: "ssr-demo-toggle", class: styles.button,
                   onclick: -> { patch(open: !state[:open]) }) do
              state[:open] ? "Hide the details" : "Show the details"
            end
          end
        end
        div(class: styles.links) do
          a(href: "/error_demo/ssr", class: styles.link) { "Open with a widget that works" }
          a(href: "/error_demo/ssr?broken=1", class: styles.link) { "Open with a broken widget" }
          a(href: "/error_demo", class: styles.link) { "Back to the error demo" }
        end
      end
    end
  end

  private

  # The fallback builds its elements through `view`: the boundary calls
  # it in its own render, on the server and in the browser.
  def widget_fallback
    ->(view, error) {
      view.div(id: "ssr-demo-fallback", class: styles.fallback) do
        view.h2(class: styles.fallback_title) { "The widget stopped" }
        view.p(class: styles.fallback_text) { "#{error.class}: #{error.message}" }
      end
    }
  end
end
