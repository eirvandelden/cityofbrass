require "test_helper"

class TranslationsTestHelperTest < ActiveSupport::TestCase
  # A plain host that is not a Minitest::Runnable, so Minitest never runs it.
  class Host
    include Minitest::Assertions

    attr_accessor :assertions, :failures, :recorded_error

    def initialize(name = "test_leaky")
      @assertions = 0
      @failures = []
      @name = name
    end

    def name = @name

    def after_teardown
      failures << recorded_error if recorded_error
    end
  end

  class GuardedHost < Host
    include TranslationsTestHelper
  end

  class OuterHost < GuardedHost
    attr_reader :outer_finished

    def after_teardown
      super
      @outer_finished = true
    end
  end

  # Offers every app locale but Italian, the way the gem's config offers English only.
  class ConfigWithoutItalian < I18n::Config
    def available_locales = [ :en, :nl ]

    def available_locales_set = [ :en, "en", :nl, "nl" ]
  end

  setup do
    @original_config = I18n.config
    @original_backend = I18n.backend
  end

  teardown do
    I18n.config = @original_config
    I18n.backend = @original_backend
  end

  test "names the test that loaded the translations under a narrowed config" do
    leak_lazily_under_narrowed_config

    error = assert_raises(Minitest::Assertion) { GuardedHost.new.assert_every_locale_loaded }

    assert_equal "TranslationsTestHelperTest::GuardedHost#test_leaky left I18n without the nl and it locales",
                 error.message
    assert_translations_back
  end

  test "names the test that eager loaded the translations under a narrowed config" do
    I18n.backend = I18n::Backend::Simple.new
    I18n.config = MissionControl::Jobs::I18nConfig.new
    I18n.eager_load!
    I18n.config = @original_config

    assert_raises(Minitest::Assertion) { GuardedHost.new.assert_every_locale_loaded }

    assert_translations_back
  end

  test "names the test that left a narrowed I18n config" do
    I18n.eager_load!
    I18n.config = MissionControl::Jobs::I18nConfig.new

    assert_raises(Minitest::Assertion) { GuardedHost.new.assert_every_locale_loaded }

    assert_equal [ :en, :nl, :it ], I18n.available_locales
    assert_translations_back
  end

  test "names a single missing locale in the singular" do
    I18n.eager_load!
    I18n.config = ConfigWithoutItalian.new

    error = assert_raises(Minitest::Assertion) { GuardedHost.new.assert_every_locale_loaded }

    assert_equal "TranslationsTestHelperTest::GuardedHost#test_leaky left I18n without the it locale", error.message
  end

  test "passes when every app locale is loaded" do
    I18n.eager_load!

    assert_nothing_raised { GuardedHost.new.assert_every_locale_loaded }
  end

  test "passes while no translation is loaded" do
    I18n.backend = I18n::Backend::Simple.new

    assert_nothing_raised { GuardedHost.new.assert_every_locale_loaded }
  end

  test "after_teardown records the leak and lets outer teardowns finish" do
    leak_lazily_under_narrowed_config
    host = OuterHost.new

    assert_nothing_raised { host.after_teardown }

    assert host.outer_finished
    assert_equal 1, host.failures.size
    assert_kind_of Minitest::Assertion, host.failures.first
  end

  test "after_teardown still reports when the base teardown recorded an error" do
    leak_lazily_under_narrowed_config
    host = GuardedHost.new
    host.recorded_error = RuntimeError.new("teardown raised")

    host.after_teardown

    assert_equal 2, host.failures.size
    assert_kind_of Minitest::Assertion, host.failures.last
  end

  test "after_teardown records nothing when every locale is loaded" do
    I18n.eager_load!
    host = GuardedHost.new

    host.after_teardown

    assert_empty host.failures
  end

  private
    def leak_lazily_under_narrowed_config
      I18n.backend = I18n::Backend::Simple.new
      I18n.config = MissionControl::Jobs::I18nConfig.new
      I18n.t("domain.game")
      I18n.config = @original_config
    end

    def assert_translations_back
      assert_equal "Spel", I18n.t("domain.game", locale: :nl)
      assert_equal "Gioco", I18n.t("domain.game", locale: :it)
    end
end
