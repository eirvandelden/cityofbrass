# Fails the test that leaves the translations without an app locale, and loads
# them again so later tests are unaffected.
module TranslationsTestHelper
  # Runs after every teardown callback, even one that raised, so a leak is always
  # reported under the test that caused it. It records the failure instead of
  # raising, so every outer after_teardown still finishes its own cleanup.
  def after_teardown
    super
    report_unloaded_locales
  end

  def assert_every_locale_loaded
    missing = unloaded_locales
    return if missing.empty?

    restore_translations

    flunk "#{self.class.name}##{name} left I18n without the #{missing.to_sentence} #{"locale".pluralize(missing.size)}"
  end

  private
    def report_unloaded_locales
      assert_every_locale_loaded
    rescue Minitest::Assertion => error
      failures << error
    end

    # A locale is missing when the loaded translations lack it, or when I18n.config
    # no longer offers it. Translations that were never loaded lack nothing.
    def unloaded_locales
      app_locales = Rails.application.config.i18n.available_locales
      loaded = I18n.backend.initialized? ? I18n.backend.available_locales : app_locales
      app_locales - (I18n.available_locales & loaded)
    end

    # The config goes back first: once eager-loaded, the backend loads again at
    # once on reload!, under whatever config is active.
    def restore_translations
      I18n.config = I18n::Config.new
      I18n.reload!
    end
end
