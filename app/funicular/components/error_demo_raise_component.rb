# The page of the error demo that raises in its render. See
# ErrorDemoComponent for what the demo shows.
#
#   /error_demo/always  raises in every render
#   /error_demo/once    raises in the first render after a visit of
#                       /error_demo, and renders after a Retry
class ErrorDemoRaiseComponent < Funicular::Component
  styles do
    container "min-h-full bg-gray-100 py-8"
    card "max-w-2xl mx-auto bg-white rounded-lg shadow-md p-8 space-y-4"
    title "text-2xl font-bold text-gray-800"
    text "text-gray-700"
    back_link "text-blue-600 hover:underline"
  end

  # Whether the "once" case raises in its next render. The flag is on the
  # class: the router makes a new instance for each mount, and an
  # instance that raised was never mounted.
  def self.armed?
    @armed != false
  end

  def self.armed=(value)
    @armed = value
  end

  def render
    if props[:mode] == "always"
      raise "This page raises on purpose (in every render)"
    end
    if ErrorDemoRaiseComponent.armed?
      ErrorDemoRaiseComponent.armed = false
      raise "This page raises on purpose (in the first render only)"
    end

    div(class: styles.container) do
      div(class: styles.card) do
        h1(class: styles.title) { "The page mounted" }
        p(class: styles.text) do
          "The first render raised, and the router showed its error page. Retry mounted the page again, and this render did not raise."
        end
        link_to routes.error_demo_path, navigate: true, class: styles.back_link do
          span { "Back to the error demo" }
        end
      end
    end
  end
end
