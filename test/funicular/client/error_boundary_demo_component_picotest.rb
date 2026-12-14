# The error boundary page of the error demo: the widget in the boundary
# raises in a render of its own patch, the boundary shows the fallback,
# and the part outside the boundary works.
class ErrorBoundaryDemoComponentTest < Funicular::Testing::DOMTest
  def setup
    super
    @router = Funicular::Router.new(container)
    @router.get('/error_demo', to: ErrorDemoComponent, as: 'error_demo')
    @router.get('/error_demo/boundary', to: ErrorBoundaryDemoComponent, as: 'error_demo_boundary')
    @router.get('/error_demo/:mode', to: ErrorDemoRaiseComponent, as: 'error_demo_raise',
                constraints: { mode: /once|always/ })
    @router_before = Funicular.router
    Funicular.instance_variable_set(:@router, @router)
    @router.navigate('/error_demo/boundary')
    drain
  end

  def teardown
    @router.stop
    Funicular.instance_variable_set(:@router, @router_before)
  end

  def test_the_page_shows_the_widget_and_the_counter
    assert_text "The widget works (attempt 1)."
    assert_text "Count: 0"
    assert_no_text "The widget stopped"
  end

  def test_the_boundary_shows_the_fallback_and_the_counter_works
    click "#boundary-demo-break"
    drain

    assert_text "The widget stopped"
    assert_text "RuntimeError: This widget raises on purpose (attempt 1)"
    assert_no_text "The widget works"
    # The page did not go to the error page of the router.
    assert_nil @router.page_error
    assert_text "Error boundary"

    click "#boundary-demo-count-up"
    drain

    assert_text "Count: 1"
    # A patch that does not change the block keeps the fallback.
    assert_text "The widget stopped"
  end

  def test_try_again_makes_a_new_widget
    click "#boundary-demo-break"
    drain
    click "#boundary-demo-try-again"
    drain

    assert_no_text "The widget stopped"
    assert_text "The widget works (attempt 2)."

    # The new widget is in a new boundary.
    click "#boundary-demo-break"
    drain
    assert_text "RuntimeError: This widget raises on purpose (attempt 2)"
  end
end
