require "test_helper"

# The HTML that the server renders for the error demo page with an
# ErrorBoundary (ErrorSsrDemoComponent).
class HomeControllerTest < ActionDispatch::IntegrationTest
  test "the server renders the widget in the boundary" do
    get "/error_demo/ssr"

    assert_response :success
    assert_includes response.body, "Error boundary on the server"
    assert_includes response.body, "The widget works."
    assert_includes response.body, "Rendered on the server at"
    assert_not_includes response.body, "The widget stopped"
  end

  test "the server renders the fallback of the boundary for a widget that raises" do
    _out, err = capture_io { get "/error_demo/ssr?broken=1" }

    # The page is there: the exception of the widget did not stop it.
    assert_response :success
    assert_includes response.body, "Error boundary on the server"
    assert_includes response.body, "The widget stopped"
    assert_includes response.body, "RuntimeError: This widget raises on purpose (in its first render)"
    assert_not_includes response.body, "The widget works."
    # The part outside the boundary is in the HTML.
    assert_includes response.body, "These details are a component of their own."
    # The log of the server has the exception.
    assert_includes err, "[Funicular] ErrorSsrDemoWidget (render) raised RuntimeError"
  end
end
