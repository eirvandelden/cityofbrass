require "test_helper"

# The walking skeleton: merged fragments end as one version on the remote, with a tag and a GitHub release.
class PublishAcceptanceTest < ActiveSupport::TestCase
  include GitRepositoryTestHelper

  setup { setup_repository }
  teardown { teardown_repository }

  test "the first merge publishes 2.0.0 past the v tags" do
    merge("major", name: "release-on-merge")
    repository.publish

    assert_equal "Version 2.0.0", origin_log.first
    assert_equal %w[ 2.0.0 v1.7.0 v1.7.1 ], origin_tags.sort
    assert_includes origin_file("CHANGELOG.md"), "## 2.0.0 - 2026-02-03"
    assert_includes origin_file("lib/city_of_brass/version.rb"), 'VERSION = "2.0.0"'
    assert_equal %w[ 2.0.0 ], created_github_releases
  end

  test "two fragments publish one major version" do
    merge("minor", name: "feature")
    merge("major", name: "break")
    repository.publish

    assert_equal %w[ 2.0.0 v1.7.0 v1.7.1 ], origin_tags.sort
    assert_equal 1, origin_log.count { |subject| subject.start_with?("Version") }
    assert_equal %w[ 2.0.0 ], created_github_releases
  end
end
