# The widget of the error boundary page. See ErrorBoundaryDemoComponent
# for what the demo shows.
#
# The button patches the state of the widget, and the render that the
# patch starts raises. No parent renders in between: the boundary around
# the widget catches the exception of this patch.
class ErrorBoundaryDemoWidget < Funicular::Component
  styles do
    panel "border border-gray-300 rounded-md p-4 space-y-3"
    panel_title "font-bold text-gray-800"
    text "text-gray-700"
    break_button "px-4 py-2 bg-red-600 text-white rounded-md hover:bg-red-700 cursor-pointer"
  end

  def initialize_state
    { broken: false }
  end

  def render
    raise "This widget raises on purpose (attempt #{props[:attempt]})" if state[:broken]

    div(class: styles.panel) do
      h2(class: styles.panel_title) { "Inside the boundary" }
      p(id: "boundary-demo-widget", class: styles.text) { "The widget works (attempt #{props[:attempt]})." }
      button(id: "boundary-demo-break", class: styles.break_button,
             onclick: -> { patch(broken: true) }) { "Break this widget" }
    end
  end
end
