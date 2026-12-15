# Reproduces the first-visit chat flow end to end on the real render
# path: local database booted (volatile under Node), ChatComponent
# mounted into jsdom, Channel.all applying its rows through the real
# write-through, and the watch(:channels) delivery re-rendering the
# preserved ChannelListComponent.
class ChatComponentTest < Funicular::Testing::DOMTest
  CHANNEL_ROWS = [
    { "id" => 1, "name" => "general", "description" => "talk" },
    { "id" => 2, "name" => "random", "description" => "anything" },
  ].freeze

  # The rows that the stubbed Channel.all answers with.
  class << self
    attr_accessor :server_rows
    # A delay of the stubbed Channel.all, and the text of the page at the
    # start of that delay.
    attr_accessor :fetch_delay_ms
    attr_accessor :text_during_fetch
  end

  class FakeSubscription
    def unsubscribe; end

    def perform(*_args); end
  end

  class FakeSubscriptions
    def create(_params, &_block)
      FakeSubscription.new
    end
  end

  class FakeConsumer
    def subscriptions
      FakeSubscriptions.new
    end
  end

  def setup
    super
    ChatComponentTest.server_rows = CHANNEL_ROWS
    ChatComponentTest.fetch_delay_ms = 0
    ChatComponentTest.text_during_fetch = nil
    Funicular::DB.__reset_boot
    Funicular::DB.__set_local_database_enabled(true)
    Channel.load_schema(
      "attributes" => {
        "id" => { "type" => "integer", "readonly" => true },
        "name" => { "type" => "string", "readonly" => true },
        "description" => { "type" => "string", "readonly" => true }
      },
      "endpoints" => {}
    )
    User.load_schema(
      "attributes" => {
        "id" => { "type" => "integer", "readonly" => true },
        "username" => { "type" => "string", "readonly" => true },
        "display_name" => { "type" => "string", "readonly" => false },
        "has_avatar" => { "type" => "boolean", "readonly" => true }
      },
      "endpoints" => {}
    )
    Funicular::DB.boot(
      models: [Channel, Draft],
      metadata: { local_database: true,
                  application_id: "chat_component_test",
                  anonymous_only: true }
    )
    # The Session.current_user stub lives in settings_component_picotest.
    Session.__test_current_user = User.new(
      "id" => 1,
      "username" => "alice",
      "display_name" => "Alice",
      "has_avatar" => false
    )
    # A real router (never started: no route-driven mounting) supplies
    # the route helpers ChannelListComponent links with, and the global
    # Funicular.router select_channel consults.
    @router = Funicular::Router.new(container)
    @router.get('/chat', to: ChatComponent, as: 'chat')
    @router.get('/settings', to: SettingsComponent, as: 'settings')
    @router_before = Funicular.router
    Funicular.instance_variable_set(:@router, @router)
  end

  def teardown
    # A mounted component keeps its watch on the channels table, and the
    # watch outlives the database of this test.
    @component.unmount if @component
    @component = nil
    Funicular.instance_variable_set(:@router, @router_before)
    Session.__test_current_user = nil
    Funicular::DB.__reset_boot
    Funicular::DB.__set_local_database_enabled(false)
  end

  def mount_chat(params = {})
    @component = ChatComponent.new(params)
    @component.runtime = Funicular::Runtime.new(@router)
    @component.mount(container)
    drain
    @component
  end

  def test_first_visit_fetch_through_renders_the_channel_list
    mount_chat
    drain 100

    # The fetch-through wrote the replica; the watch delivery must have
    # re-rendered the (preserved) channel list.
    assert_equal 2, Channel.local.count
    assert_text "# general"
    assert_text "# random"
  end

  def test_a_remount_renders_instantly_from_the_replica
    mount_chat
    drain 100
    @component.unmount

    # Second visit (Settings and back): the initial watch
    # materialization alone must show the channels.
    mount_chat
    assert_text "# general"
  end

  def test_the_replica_shows_the_channels_while_the_server_is_slow
    mount_chat
    drain 100
    @component.unmount

    # The second visit: the answer of the server takes a while.
    ChatComponentTest.fetch_delay_ms = 60
    mount_chat
    drain 200

    shown = ChatComponentTest.text_during_fetch.to_s
    assert_equal "# general", shown.include?("# general") ? "# general" : shown
  end

  def test_the_replica_shows_the_channels_under_the_layout_while_the_server_is_slow
    Channel.__apply_fetch("/channels", CHANNEL_ROWS)
    router = Funicular::Router.new(container)
    router.layout(AppLayoutComponent) do
      router.get('/chat', to: ChatComponent, as: 'chat')
      router.get('/settings', to: SettingsComponent, as: 'settings')
      router.get('/error_demo', to: SettingsComponent, as: 'error_demo')
    end
    router.get('/blog', to: SettingsComponent, as: 'blog')
    Funicular.instance_variable_set(:@router, router)

    ChatComponentTest.fetch_delay_ms = 60
    router.navigate('/chat')
    drain 200
    router.stop

    shown = ChatComponentTest.text_during_fetch.to_s
    assert_equal "# general", shown.include?("# general") ? "# general" : shown
  end

  def test_the_first_channel_is_selected_without_a_requested_channel
    mount_chat
    drain 100

    assert_equal 1, @component.state[:current_channel].id
  end

  def test_the_requested_channel_is_selected
    mount_chat(channel_id: "2")
    drain 100

    assert_equal 2, @component.state[:current_channel].id
  end

  def test_a_requested_channel_that_the_server_deleted_falls_back_to_the_first_one
    mount_chat(channel_id: "9")
    drain 100

    assert_equal 1, @component.state[:current_channel].id
  end

  def test_a_selected_channel_that_the_server_deleted_is_replaced
    mount_chat
    drain 100
    # The replica still lists channel 2, and the user selects it.
    @component.select_channel(Channel.local.find(2))
    assert_equal 2, @component.state[:current_channel].id

    # The server deleted it: the next answer does not list it.
    ChatComponentTest.server_rows = [CHANNEL_ROWS[0]]
    @component.load_channels
    drain 100

    assert_equal 1, Channel.local.count
    assert_equal 1, @component.state[:current_channel].id
    assert_no_text "# random"
  end

  def test_a_selected_channel_that_the_server_still_has_stays
    mount_chat
    drain 100
    @component.select_channel(Channel.local.find(2))

    @component.load_channels
    drain 100

    assert_equal 2, @component.state[:current_channel].id
  end

  def test_no_channel_is_selected_when_the_server_has_none
    mount_chat
    drain 100

    ChatComponentTest.server_rows = []
    @component.load_channels
    drain 100

    assert_nil @component.state[:current_channel]
    assert_equal false, @component.state[:loading]
  end
end

class Channel
  # Mirrors Model.all's contract: the whole collection reaches the
  # replica BEFORE the callback runs, and a row that the path listed
  # before and does not list now leaves.
  def self.all(&block)
    rows = ChatComponentTest.server_rows
    # A slow server: the task of the caller waits for the answer here,
    # as it does in Funicular::HTTP. What the page shows meanwhile is
    # what the user sees until the answer arrives.
    delay = ChatComponentTest.fetch_delay_ms
    if delay && delay > 0
      ChatComponentTest.text_during_fetch = JS.document.body[:textContent].to_s
      JS.global.eval("new Promise((r) => setTimeout(r, #{delay}))").await
    end
    __apply_fetch("/channels", rows)
    instances = []
    i = 0
    while i < rows.size
      instances << new(rows[i])
      i += 1
    end
    block.call(instances, nil)
  end
end

module Funicular
  module Cable
    def self.create_consumer(_url)
      ChatComponentTest::FakeConsumer.new
    end
  end
end
