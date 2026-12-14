# The error boundary page of the error demo (/error_demo/boundary).
#
# What the demo shows: Funicular::ErrorBoundary stops an exception at a
# part of a page. The widget in the boundary raises, the boundary puts
# its fallback in the place of the widget, and the counter beside it
# works as before. The page does not go to the error page of the router.
#
# The widget raises in a render that its own `patch` starts (a click of
# its button). A boundary also catches an exception of the first render,
# of `component_mounted` and of `component_updated`. It does not catch an
# exception of an event handler that does not render.
#
# The error goes to the console of the browser (console.error), the same
# line as without a boundary:
#
#   [Funicular] ErrorBoundaryDemoWidget (update) raised RuntimeError: ...
#
# How the widget comes back: the fallback stays until the parent renders
# the boundary with a changed block. "Try again" patches `attempt`, a
# prop of the widget, so the page makes a new boundary and a new widget.
# A patch that does not change the block (the counter) keeps the fallback.
class ErrorBoundaryDemoComponent < Funicular::Component
  styles do
    container "min-h-full bg-gray-100 py-8"
    card "max-w-2xl mx-auto bg-white rounded-lg shadow-md p-8 space-y-4"
    title "text-2xl font-bold text-gray-800"
    text "text-gray-700"
    columns "grid grid-cols-2 gap-4"
    panel "border border-gray-300 rounded-md p-4 space-y-3"
    panel_title "font-bold text-gray-800"
    fallback "border border-red-300 bg-red-50 rounded-md p-4 space-y-3"
    fallback_title "font-bold text-red-800"
    fallback_text "font-mono text-sm text-red-700 break-all"
    button "px-4 py-2 bg-blue-600 text-white rounded-md hover:bg-blue-700 cursor-pointer"
    back_link "text-blue-600 hover:underline"
  end

  def initialize_state
    { attempt: 1, count: 0 }
  end

  def render
    div(class: styles.container) do
      div(class: styles.card) do
        h1(class: styles.title) { "Error boundary" }
        p(class: styles.text) do
          "The widget on the left is in a Funicular::ErrorBoundary. \"Break this widget\" makes its next render raise. The boundary shows a fallback in its place, and the counter on the right still counts."
        end
        div(class: styles.columns) do
          component(Funicular::ErrorBoundary, fallback: widget_fallback) do
            component(ErrorBoundaryDemoWidget, attempt: state[:attempt])
          end
          div(class: styles.panel) do
            h2(class: styles.panel_title) { "Outside the boundary" }
            p(id: "boundary-demo-count", class: styles.text) { "Count: #{state[:count]}" }
            button(id: "boundary-demo-count-up", class: styles.button,
                   onclick: -> { patch(count: state[:count] + 1) }) { "Count up" }
          end
        end
        link_to routes.error_demo_path, navigate: true, class: styles.back_link do
          span { "Back to the error demo" }
        end
      end
    end
  end

  private

  # The fallback builds its elements through `view`: the boundary calls
  # it in its own render. `patch` here is the patch of this page.
  def widget_fallback
    ->(view, error) {
      view.div(class: styles.fallback) do
        view.h2(class: styles.fallback_title) { "The widget stopped" }
        view.p(class: styles.fallback_text) { "#{error.class}: #{error.message}" }
        view.button(id: "boundary-demo-try-again", class: styles.button,
                    onclick: -> { patch(attempt: state[:attempt] + 1) }) { "Try again" }
      end
    }
  end
end
