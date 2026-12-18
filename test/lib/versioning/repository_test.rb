require "test_helper"

class Versioning::RepositoryTest < ActiveSupport::TestCase
  include GitRepositoryTestHelper

  setup { setup_repository(version: "2.0.0", tags: %w[ 2.0.0 ]) }
  teardown { teardown_repository }

  test "untagged_commits? is true before any version commit" do
    assert_predicate repository, :untagged_commits?
  end

  test "a run with nothing merged publishes nothing" do
    merge("minor")
    repository.publish
    calls = @runner.gh_calls.size
    before = origin_log

    assert_nil repository.publish
    assert_not_predicate repository, :untagged_commits?
    assert_equal before, origin_log
    assert_equal calls + 1, @runner.gh_calls.size, "only the GitHub release list runs"
  end

  test "publish returns the published version" do
    merge("minor")

    assert_equal "2.1.0", repository.publish.to_s
  end

  test "the latest version is the max of the version file and the tags" do
    assert_equal "2.0.0", repository.latest_version.to_s
    %w[ 2.4.0 0.9.0 not-a-version v9.9.9 ].each { |tag| sh(@work, "git", "update-ref", "refs/tags/#{tag}", "HEAD") }

    assert_equal "2.4.0", repository.latest_version.to_s
  end

  test "an unreadable version file stops the run" do
    write("lib/city_of_brass/version.rb", "module CityOfBrass; end\n")
    commit_all("break the version file")
    sh(@work, "git", "push", "-q", "origin", "HEAD:main")
    before = origin_log

    assert_raises(ArgumentError) { repository.publish }
    assert_equal before, origin_log
  end

  test "a minor fragment publishes the next minor version and removes the fragment" do
    merge("minor")
    repository.publish

    assert_equal "Version 2.1.0", origin_log.first
    assert_includes origin_tags, "2.1.0"
    assert_includes origin_file("CHANGELOG.md"), "## 2.1.0 - 2026-02-03"
    assert_includes origin_file("lib/city_of_brass/version.rb"), 'VERSION = "2.1.0"'
    assert_equal "changelog.d/README.md",
sh(@origin, "git", "ls-tree", "-r", "--name-only", "main", "changelog.d").strip
    assert_equal %w[ 2.1.0 ], created_github_releases
  end

  test "a fragment with a non-ASCII file name is read and removed" do
    merge("minor", name: "café")
    repository.publish

    assert_includes origin_file("CHANGELOG.md"), "**café**"
    assert_equal "changelog.d/README.md",
                 sh(@origin, "git", "ls-tree", "-r", "--name-only", "main", "changelog.d").strip
  end

  test "a merge without a fragment publishes a patch" do
    write("README.md", "docs\n")
    commit_all("docs only")
    sh(@work, "git", "push", "-q", "origin", "HEAD:main")
    repository.publish

    assert_includes origin_tags, "2.0.1"
    assert_includes origin_file("CHANGELOG.md"), "## 2.0.1 - 2026-02-03\n\n## 1.7.1"
  end

  test "a second merge after a version makes a second version" do
    merge("minor", name: "first")
    repository.publish
    merge("patch", name: "second")
    repository.publish

    assert_equal %w[ 2.0.0 2.1.0 2.1.1 ], origin_tags.sort
  end

  test "fragments from several merges share one version" do
    %w[ one two three ].zip(%w[ minor major patch ]).each { |name, level| merge(level, name: name) }
    repository.publish

    assert_equal %w[ 2.0.0 3.0.0 ], origin_tags.sort
    assert_equal 1, origin_log.count { |subject| subject.start_with?("Version") }
    %w[ one two three ].each { |name| assert_includes origin_file("CHANGELOG.md"), "**#{name}**" }
  end

  test "an invalid fragment stops the run and names it" do
    write("changelog.d/bad.md", "---\nlevel: huge\n---\n\n### Added\n- x\n")
    commit_all("bad fragment")
    sh(@work, "git", "push", "-q", "origin", "HEAD:main")
    before = origin_log

    error = assert_raises(Versioning::Fragment::Invalid) { repository.publish }
    assert_includes error.message, "changelog.d/bad.md"
    assert_equal before, origin_log
  end

  test "a rejected push leaves the branch and the tag unchanged" do
    merge("minor")
    reject_pushes
    before = origin_log

    error = assert_raises(Versioning::Shell::Failed) { repository.publish }
    assert_includes error.message, "protected branch"
    assert_equal before, origin_log
    assert_equal %w[ 2.0.0 ], origin_tags
    assert_equal %w[ 2.0.0 ], sh(@work, "git", "tag", "--list").lines.map(&:strip)
  end

  test "a rejected attempt asks origin for its tags once" do
    merge("minor")
    reject_pushes
    calls = []
    recorder = Object.new
    recorder.define_singleton_method(:call) do |command|
      calls << command if command[1] == "ls-remote"
      @inner.call(command)
    end
    recorder.instance_variable_set(:@inner, @runner)

    assert_raises(Versioning::Shell::Failed) { Versioning::Repository.new(root: @work, runner: recorder).publish }
    assert_equal [ %w[ git ls-remote --tags origin ] ] * Versioning::Repository::ATTEMPTS, calls
  end

  test "a major fragment arriving mid run is in the retried version" do
    merge("minor")
    race_with_late_major
    repository.publish

    assert_equal %w[ 2.0.0 3.0.0 ], origin_tags.sort
    assert_includes origin_file("CHANGELOG.md"), "**late**"
  end

  test "the push is atomic" do
    merge("minor")
    pushes = []
    spy = ->(command) { pushes << command if command.include?("--atomic") }
    @runner.before_push = -> { }
    recorder = Object.new
    recorder.define_singleton_method(:call) { |command| spy.call(command).then { @inner.call(command) } }
    recorder.instance_variable_set(:@inner, @runner)
    Versioning::Repository.new(root: @work, runner: recorder, clock: -> { Date.new(2026, 2, 3) }).publish

    assert_equal [ %w[ git push --atomic origin HEAD:refs/heads/main refs/tags/2.1.0 ] ], pushes
  end

  test "a tag on another commit stops reconcile" do
    merge("minor")
    repository.publish
    other = sh(@origin, "git", "rev-parse", "main~1").strip
    sh(@origin, "git", "update-ref", "refs/tags/2.1.0", other)
    @runner.github_releases

    assert_raises(Versioning::Shell::Failed) { repository.reconcile }
    assert_equal other, sh(@origin, "git", "rev-parse", "2.1.0").strip
  end

  test "reconcile tags a missed version commit and makes its GitHub release" do
    merge("minor", name: "first")
    @runner.create_fails = true
    assert_raises(Versioning::Shell::Failed) { repository.publish }
    assert_includes origin_tags, "2.1.0"

    @runner.create_fails = false
    merge("patch", name: "second")
    repository.publish

    assert_equal %w[ 2.1.0 2.1.1 ], created_github_releases.last(2)
  end

  test "reconcile repairs every version commit without a tag or GitHub release oldest first" do
    merge("minor", name: "first")
    repository.publish
    merge("patch", name: "second")
    repository.publish
    %w[ 2.1.0 2.1.1 ].each { |tag| [ @origin, @work ].each { |dir| sh(dir, "git", "tag", "-d", tag) } }
    @runner.gh_calls.clear
    @runner.github_releases
    repository.reconcile

    assert_equal %w[ 2.1.0 2.1.1 ], created_github_releases
    assert_equal %w[ 2.0.0 2.1.0 2.1.1 ], origin_tags.sort
  end

  test "reconcile fails closed on a gh error" do
    merge("minor")
    repository.publish
    @runner.list_fails = true

    assert_raises(Versioning::Shell::Failed) { repository.reconcile }
  end

  test "the version commit holds only the stamped paths" do
    merge("minor")
    write("stray.txt", "x\n")
    repository.publish
    changed = sh(@origin, "git", "diff-tree", "--no-commit-id", "--name-only", "-r", "main").lines.map(&:chomp)

    assert_equal %w[ CHANGELOG.md changelog.d/minor.md lib/city_of_brass/version.rb ], changed.sort
  end

  test "the version commit skips ci" do
    merge("minor")
    repository.publish

    assert_includes sh(@origin, "git", "log", "-1", "--format=%B", "main"), "[skip ci]"
  end

  private
    def reject_pushes
      hook = File.join(@origin, "hooks/pre-receive")
      File.write(hook, "#!/bin/sh\necho 'refusing: protected branch' >&2\nexit 1\n")
      FileUtils.chmod(0o755, hook)
    end

    def race_with_late_major
      raced = false
      @runner.before_push = lambda do
        next if raced

        raced = true
        push_late_major
      end
    end

    def push_late_major
      other = File.join(@tmp, "other")
      sh(@tmp, "git", "clone", "-q", @origin, other)
      configure(other)
      fragment("major", name: "late", dir: other)
      commit_all("late major", dir: other)
      sh(other, "git", "push", "-q", "origin", "HEAD:main")
    end
end
