module Versioning
  # Publishes the next Version from this checkout to origin. It makes every git and gh call.
  class Repository
    ATTEMPTS = 3
    TAGS = "[0-9]*.[0-9]*.[0-9]*".freeze
    SUBJECT = /\AVersion (\d+\.\d+\.\d+)\z/
    FRAGMENTS = "changelog.d".freeze
    VERSION_PATH = "lib/city_of_brass/version.rb".freeze
    CHANGELOG_PATH = "CHANGELOG.md".freeze
    STAMPED = [ VERSION_PATH, CHANGELOG_PATH ].freeze

    def initialize(root: Dir.pwd, branch: "main", runner: Shell.new(root), clock: -> { Date.current })
      @root = root
      @branch = branch
      @runner = runner
      @clock = clock
    end

    # The published Version, or nil when main has no untagged commit.
    def publish
      ATTEMPTS.times do
        refresh
        reconcile
        return unless untagged_commits?

        version = attempt
        return published(version) if version
      end
      raise Shell::Failed, "the version push was rejected #{ATTEMPTS} times: #{@push_error}"
    end

    # Tags the version commits after the newest one with a GitHub release, then makes their GitHub releases.
    def reconcile
      commits = version_commits
      with_github_release = github_release_tags
      newest = commits.rindex { |_sha, version| with_github_release.include?(version) }
      commits.drop(newest ? newest + 1 : 0).each { |sha, version| repair(sha, version) }
    end

    # The max of the version file in the checkout and the X.Y.Z tags.
    def latest_version
      current = Version.in_source(File.read(File.join(@root, VERSION_PATH)))
      tagged = git("tag", "--list", TAGS).lines.filter_map { |tag| parse(tag.strip) }
      [ current, *tagged ].max
    end

    def untagged_commits?
      last = version_commits.last
      last ? git("rev-list", "--count", "#{last.first}..HEAD").to_i.positive? : true
    end

    private
      def refresh
        git("fetch", "origin", @branch, "--tags")
        git("reset", "--hard", "origin/#{@branch}")
      end

      def git(*arguments)
        @runner.call([ "git", *arguments ])
      end

      # Oldest first: [sha, version] of every version commit on the branch.
      def version_commits
        git("log", "--reverse", "--format=%H%x09%s").lines.filter_map do |line|
          sha, subject = line.chomp.split("\t", 2)
          [ sha, Regexp.last_match(1) ] if subject.to_s.match(SUBJECT)
        end
      end

      def github_release_tags
        @runner.call(%w[ gh release list --limit 200 --json tagName --jq .[].tagName ]).lines.map(&:strip)
      end

      def repair(sha, tag)
        remote = git("ls-remote", "--tags", "origin", "refs/tags/#{tag}").split.first
        raise Shell::Failed, "tag #{tag} points at #{remote}, not #{sha}" if remote && remote != sha

        push_tag(tag, sha) unless remote
        create_github_release(tag, sha)
      end

      def push_tag(tag, sha)
        git("update-ref", "refs/tags/#{tag}", sha)
        git("push", "origin", "refs/tags/#{tag}")
      end

      def create_github_release(tag, sha)
        notes = section(git("show", "#{sha}:#{CHANGELOG_PATH}"), tag)
        @runner.call([ "gh", "release", "create", tag, "--verify-tag", "--title", tag, "--notes", notes ])
      end

      def section(changelog, version)
        changelog[/^## #{Regexp.escape(version)} - .*?(?=^## |\z)/m].to_s.strip
      end

      def attempt
        bump = Bump.plan(latest: latest_version, fragments: fragments, date: @clock.call)
        commit(bump)
        pushed?(bump.version) ? bump.version : rollback
      rescue StandardError
        rollback
        raise
      end

      def parse(text)
        Version.parse(text)
      rescue ArgumentError
        nil
      end

      def fragments
        fragment_paths.map { |path| Fragment.read(File.join(@root, path)) }
      end

      def fragment_paths
        listed = git("ls-files", FRAGMENTS).lines.map(&:chomp).select { |path| path.end_with?(".md") }
        (listed - [ "#{FRAGMENTS}/README.md" ]).sort_by { |path| [ added_at(path), path ] }
      end

      def added_at(path)
        git("log", "--diff-filter=A", "--format=%ct", "--", path).lines.last.to_i
      end

      def commit(bump)
        tag = bump.version.to_s
        raise Shell::Failed, "tag #{tag} already exists" unless git("tag", "--list", tag).strip.empty?

        git("rm", "-q", "--", *bump.consumed) if bump.consumed.any?
        stamp(bump)
        git("add", *STAMPED)
        git("commit", "-q", "-m", "Version #{tag}", "-m", "[skip ci]")
        verify_commit
      end

      def stamp(bump)
        write(VERSION_PATH) { |source| bump.stamp_version(source) }
        write(CHANGELOG_PATH) { |text| bump.stamp_changelog(text) }
      end

      def write(path)
        full = File.join(@root, path)
        File.write(full, yield(File.read(full)))
      end

      def verify_commit
        changed = git("diff-tree", "--no-commit-id", "--name-only", "-r", "HEAD").lines.map(&:chomp)
        stray = changed.reject { |path| STAMPED.include?(path) || path.start_with?("#{FRAGMENTS}/") }
        raise Shell::Failed, "the version commit would hold #{stray.join(', ')}" if stray.any?
      end

      def pushed?(version)
        git("update-ref", "refs/tags/#{version}", "HEAD")
        git("push", "--atomic", "origin", "HEAD:refs/heads/#{@branch}", "refs/tags/#{version}")
        true
      rescue Shell::Failed => error
        @push_error = error.message
        false
      end

      def rollback
        remote = remote_tags
        git("tag", "--list", TAGS).lines.map(&:strip).each { |tag| git("tag", "-d", tag) unless remote.include?(tag) }
        git("reset", "--hard", "origin/#{@branch}")
        nil
      end

      def remote_tags
        git("ls-remote", "--tags", "origin").lines.map do |line|
          line.split.last.delete_prefix("refs/tags/").delete_suffix("^{}")
        end
      end

      def published(version)
        create_github_release(version.to_s, git("rev-parse", "HEAD").strip)
        version
      end
  end
end
