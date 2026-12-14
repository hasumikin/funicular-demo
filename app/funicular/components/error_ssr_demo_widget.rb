# The widget of the server-rendered error page. See ErrorSsrDemoComponent
# for what the demo shows.
#
# The prop `broken` makes the first render raise, on the server and in
# the browser. The button makes a later render raise: it patches the
# state of the widget, and the render of that patch raises.
class ErrorSsrDemoWidget < Funicular::Component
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
    raise "This widget raises on purpose (in its first render)" if props[:broken]
    raise "This widget raises on purpose (after a click)" if state[:broken]

    div(class: styles.panel) do
      h2(class: styles.panel_title) { "Inside the boundary" }
      p(id: "ssr-demo-widget", class: styles.text) { "The widget works." }
      button(id: "ssr-demo-break", class: styles.break_button,
             onclick: -> { patch(broken: true) }) { "Break this widget" }
    end
  end
end
