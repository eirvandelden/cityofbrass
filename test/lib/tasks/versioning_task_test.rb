require "test_helper"
require "open3"
require "minitest/mock"
require "versioning"

class VersioningTaskTest < ActiveSupport::TestCase
  test "refuses without PUBLISH_VERSION and runs no git" do
    TaskDefinitions.read_once
    before = git_state

    with_publish_version(nil) do
      assert_raises(SystemExit) { capture_io { Rake::Task["versioning:publish"].execute } }
    end

    assert_equal before, git_state
  end

  test "prints the published version" do
    assert_equal "published 2.0.0\n", publish_output(Versioning::Version.parse("2.0.0"))
  end

  test "says nothing to publish when nothing merged since the last version" do
    assert_equal "nothing to publish\n", publish_output(nil)
  end

  test "the command reaches the guard" do
    before = git_state
    environment = { "PUBLISH_VERSION" => nil }
    output, status = Open3.capture2e(environment, "bin/rails", "versioning:publish", chdir: Rails.root.to_s)

    assert_not_predicate status, :success?
    assert_includes output, "runs only in the release workflow"
    assert_equal before, git_state
  end

  test "the app boots for the task without libvips, which the release job does not install" do
    without_libvips = Rails.root.join("test/support/without_libvips")
    environment = { "RAILS_ENV" => "test", "CI" => "1", "PUBLISH_VERSION" => nil, "RUBYOPT" => "-I#{without_libvips}" }
    script = "print ActiveStorage::VIPS_AVAILABLE"
    output, status = Open3.capture2e(environment, "bin/rails", "runner", script, chdir: Rails.root.to_s)

    assert_predicate status, :success?, output
    assert_equal "false", output.lines.last
  end

  private
    def publish_output(published)
      TaskDefinitions.read_once
      repository = Struct.new(:publish).new(published)
      output = nil
      with_publish_version("1") do
        Versioning::Repository.stub(:new, repository) { output, = capture_io { Rake::Task["versioning:publish"].execute } }
      end
      output
    end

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
