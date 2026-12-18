require "test_helper"
require "open3"

class VersioningTaskTest < ActiveSupport::TestCase
  test "refuses without PUBLISH_VERSION and runs no git" do
    TaskDefinitions.read_once
    before = git_state

    with_publish_version(nil) do
      assert_raises(SystemExit) { capture_io { Rake::Task["versioning:publish"].execute } }
    end

    assert_equal before, git_state
  end

  test "the command reaches the guard" do
    before = git_state
    environment = { "PUBLISH_VERSION" => nil }
    output, status = Open3.capture2e(environment, "bin/rails", "versioning:publish", chdir: Rails.root.to_s)

    assert_not_predicate status, :success?
    assert_includes output, "runs only in the release workflow"
    assert_equal before, git_state
  end

  private
    def git_state
      %w[ rev-parse\ HEAD status\ --porcelain ].map { |command| `git -C #{Rails.root} #{command}` }
    end

    def with_publish_version(value)
      original = ENV["PUBLISH_VERSION"]
      ENV["PUBLISH_VERSION"] = value
      yield
    ensure
      ENV["PUBLISH_VERSION"] = original
    end
end
