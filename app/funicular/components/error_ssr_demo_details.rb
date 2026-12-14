# The part of the server-rendered error page that a button hides. See
# ErrorSsrDemoComponent for what the demo shows.
#
# The hydrate of the page makes this component. A patch of the page then
# puts a paragraph in its place.
class ErrorSsrDemoDetails < Funicular::Component
  styles do
    text "text-gray-700"
  end

  def render
    p(id: "ssr-demo-details", class: styles.text) do
      "These details are a component of their own. The server rendered them, and the hydrate made the component."
    end
  end
end
