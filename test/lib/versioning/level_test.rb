require "test_helper"

class Versioning::LevelTest < ActiveSupport::TestCase
  test "parse refuses an unknown level" do
    error = assert_raises(Versioning::Fragment::Invalid) { Versioning::Level.parse("huge") }

    assert_includes error.message, "unknown level"
  end

  test "parse refuses a missing level" do
    assert_raises(Versioning::Fragment::Invalid) { Versioning::Level.parse(nil) }
  end

  test "max picks major" do
    levels = %w[ minor major patch ].map { |name| Versioning::Level.parse(name) }

    assert_equal "major", levels.max.to_s
    assert_predicate levels.max, :major?
  end

  test "major? is false below major" do
    assert_not_predicate Versioning::Level.parse("minor"), :major?
  end
end
