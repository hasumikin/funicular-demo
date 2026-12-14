# Drives a real router to the pages of the error demo: a page that raises
# in its render gets the error page of the router at the outlet, and the
# layout stays.
class ErrorDemoComponentTest < Funicular::Testing::DOMTest
  class Shell < Funicular::Component
    def render
      div do
        h1 { "demo shell" }
        outlet
      end
    end
  end

  def setup
    super
    ErrorDemoRaiseComponent.armed = true
    @router = Funicular::Router.new(container)
    @router.layout(Shell) do
      @router.get('/error_demo', to: ErrorDemoComponent, as: 'error_demo')
      @router.get('/error_demo/boundary', to: ErrorBoundaryDemoComponent, as: 'error_demo_boundary')
      @router.get('/error_demo/:mode', to: ErrorDemoRaiseComponent, as: 'error_demo_raise',
                  constraints: { mode: /once|always/ })
    end
    @router_before = Funicular.router
    Funicular.instance_variable_set(:@router, @router)
  end

  def teardown
    @router.stop
    Funicular.instance_variable_set(:@router, @router_before)
  end

  def test_the_entry_page_does_not_raise
    @router.navigate('/error_demo')
    drain

    assert_text "Error demo"
    assert_text "Raise once"
    assert_nil @router.page_error
  end

  def test_raise_once_shows_the_error_page_and_retry_mounts_the_page
    @router.navigate('/error_demo')
    drain
    @router.navigate('/error_demo/once')
    drain

    assert_text "demo shell"
    assert_equal "This page raises on purpose (in the first render only)", @router.page_error.message
    assert_no_text "The page mounted"

    @router.retry_page
    drain

    assert_nil @router.page_error
    assert_text "demo shell"
    assert_text "The page mounted"
  end

  def test_raise_always_comes_back_to_the_error_page
    @router.navigate('/error_demo/always')
    drain
    assert_equal "This page raises on purpose (in every render)", @router.page_error.message

    @router.retry_page
    drain
    assert_equal "This page raises on purpose (in every render)", @router.page_error.message
    assert_text "demo shell"

    # Another page takes the place of the error page.
    @router.navigate('/error_demo')
    drain
    assert_nil @router.page_error
    assert_text "Error demo"
  end
end
