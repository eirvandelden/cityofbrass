require "versioning"
require "tmpdir"
require "fileutils"

# Builds a throwaway git repository with a bare repository as origin.
module GitRepositoryTestHelper
  VERSION_FILE = %(module CityOfBrass\n  VERSION = "1.7.1"\nend\n).freeze
  CHANGELOG = "# Changelog\n\n## 1.7.1 - 2018-03-06\n\n### Added\n- upstream\n".freeze

  # Runs gh as a recording fake; everything else is real git.
  class Runner
    attr_reader :gh_calls
    attr_accessor :before_push, :list_fails, :create_fails

    def initialize(root)
      @shell = Versioning::Shell.new(root)
      @gh_calls = []
      @github_releases = []
    end

    def github_releases(*tags)
      @github_releases = tags
    end

    def call(command)
      return gh(command) if command.first == "gh"

      before_push&.call if command[1] == "push" && command.include?("--atomic")
      @shell.call(command)
    end

    private
      def gh(command)
        @gh_calls << command
        list = command[1..2] == %w[ release list ]
        raise Versioning::Shell::Failed, "gh failed" if list ? list_fails : create_fails

        @github_releases << command[3] unless list
        list ? "#{@github_releases.join("\n")}\n" : ""
      end
  end

  def setup_repository(version: "1.7.1", tags: %w[ v1.7.0 v1.7.1 ])
    @tmp = Dir.mktmpdir
    @origin = File.join(@tmp, "origin.git")
    @work = File.join(@tmp, "work")
    @git_dir = ENV.delete("GIT_DIR")
    sh(@tmp, "git", "init", "-q", "--bare", "-b", "main", @origin)
    sh(@tmp, "git", "clone", "-q", @origin, @work)
    configure(@work)
    seed(version, tags)
    @runner = Runner.new(@work)
  end

  def teardown_repository
    FileUtils.remove_entry(@tmp)
    ENV["GIT_DIR"] = @git_dir if @git_dir
  end

  def repository(**options)
    Versioning::Repository.new(root: @work, runner: @runner, clock: -> { Date.new(2026, 2, 3) }, **options)
  end

  def configure(dir)
    sh(dir, "git", "config", "user.email", "test@example.com")
    sh(dir, "git", "config", "user.name", "Test")
    sh(dir, "git", "config", "core.hooksPath", "/dev/null")
    sh(dir, "git", "config", "commit.gpgsign", "false")
    sh(dir, "git", "checkout", "-q", "-B", "main")
  end

  def sh(dir, *command)
    Versioning::Shell.new(dir).call(command)
  end

  def write(path, content, dir: @work)
    full = File.join(dir, path)
    FileUtils.mkdir_p(File.dirname(full))
    File.write(full, content)
  end

  def commit_all(message, dir: @work)
    sh(dir, "git", "add", "-A")
    sh(dir, "git", "commit", "-q", "-m", message)
  end

  def fragment(level, name: level, dir: @work, upgrading: nil)
    steps = upgrading || (level == "major" ? "\n### Upgrading\n1. Do the thing.\n" : "")
    write("changelog.d/#{name}.md", "---\nlevel: #{level}\n---\n\n### Added\n- **#{name}** text\n#{steps}", dir: dir)
  end

  def merge(level, name: level)
    fragment(level, name: name)
    commit_all("merge #{name}")
    sh(@work, "git", "push", "-q", "origin", "HEAD:main")
  end

  def origin_log
    sh(@origin, "git", "log", "--format=%s", "main").lines.map(&:chomp)
  end

  def origin_tags
    sh(@origin, "git", "tag", "--list").lines.map(&:chomp)
  end

  def origin_file(path)
    sh(@origin, "git", "show", "main:#{path}")
  end

  def created_github_releases
    @runner.gh_calls.select { |call| call[1..2] == %w[ release create ] }.map { |call| call[3] }
  end

  private
    def seed(version, tags)
      write("lib/city_of_brass/version.rb", VERSION_FILE.sub("1.7.1", version))
      write("CHANGELOG.md", CHANGELOG)
      write("changelog.d/README.md", "readme\n")
      commit_all("initial")
      tags.each { |tag| sh(@work, "git", "update-ref", "refs/tags/#{tag}", "HEAD") }
      sh(@work, "git", "push", "-q", "-u", "origin", "HEAD:main", "--tags")
    end
end
