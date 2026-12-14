# The server-rendered page of the error demo, in the browser. The router
# mounts the page here: the test support has no server markup to hydrate.
# test/controllers/home_controller_test.rb has the HTML of the server.
class ErrorSsrDemoComponentTest < Funicular::Testing::DOMTest
  def setup
    super
    @router = Funicular::Router.new(container)
    @router.get('/error_demo/ssr', to: ErrorSsrDemoComponent, as: 'error_demo_ssr')
    @router_before = Funicular.router
    Funicular.instance_variable_set(:@router, @router)
  end

  def teardown
    @router.stop
    Funicular.instance_variable_set(:@router, @router_before)
  end

  def test_the_page_shows_the_widget_and_the_details
    @router.navigate('/error_demo/ssr')
    drain

    assert_text "The widget works."
    assert_text "These details are a component of their own."
    assert_text "Rendered in the browser"
    assert_no_text "The widget stopped"
  end

  def test_the_query_makes_the_first_render_of_the_widget_raise
    @router.navigate('/error_demo/ssr?broken=1')
    drain

    assert_text "The widget stopped"
    assert_text "RuntimeError: This widget raises on purpose (in its first render)"
    assert_no_text "The widget works."
    # The page is there, not the error page of the router.
    assert_nil @router.page_error
    assert_text "These details are a component of their own."
  end

  def test_the_button_breaks_the_widget
    @router.navigate('/error_demo/ssr')
    drain
    click "#ssr-demo-break"
    drain

    assert_text "The widget stopped"
    assert_text "RuntimeError: This widget raises on purpose (after a click)"
    assert_text "These details are a component of their own."
  end

  def test_the_toggle_puts_a_paragraph_in_the_place_of_the_details
    @router.navigate('/error_demo/ssr')
    drain
    click "#ssr-demo-toggle"
    drain

    assert_text "The details are hidden."
    assert_no_text "These details are a component of their own."

    click "#ssr-demo-toggle"
    drain
    assert_text "These details are a component of their own."
    assert_no_text "The details are hidden."
  end
end
