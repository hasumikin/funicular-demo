# Drives a real router to a path that no route matches: the page set by
# router.not_found shows with the path, and a navigation to a route takes
# it away.
class NotFoundComponentTest < Funicular::Testing::DOMTest
  class ChatPage < Funicular::Component
    def render
      div { "chat page" }
    end
  end

  class BlogPage < Funicular::Component
    def render
      div { "blog page" }
    end
  end

  def setup
    super
    @router = Funicular::Router.new(container)
    @router.get('/chat', to: ChatPage, as: 'chat')
    @router.get('/blog', to: BlogPage, as: 'blog')
    @router.not_found(NotFoundComponent)
    @router_before = Funicular.router
    Funicular.instance_variable_set(:@router, @router)
  end

  def teardown
    @router.stop
    Funicular.instance_variable_set(:@router, @router_before)
  end

  def test_a_path_with_no_route_shows_the_page_with_the_path
    @router.navigate('/error_dem?x=1')
    drain

    assert_text "Page not found"
    assert_text "/error_dem?x=1"
    assert_selector "a[href='/chat']"
    assert_selector "a[href='/blog']"
  end

  def test_a_navigation_from_a_page_takes_the_page_away
    @router.navigate('/chat')
    drain
    assert_text "chat page"

    @router.navigate('/nowhere')
    drain
    assert_no_text "chat page"
    assert_text "Page not found"

    @router.navigate('/blog')
    drain
    assert_text "blog page"
    assert_no_text "Page not found"
  end
end
