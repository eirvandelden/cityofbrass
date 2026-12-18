# Plan: Release a version on every merge to main

Author: Etienne van Delden de la Haije. Status: accepted (2026-12-18). Type: chore. Delivery: autonomous. Codex: no.

## Problem

Nobody can tell which code of cityofbrass runs where, or what changed between two merges. The repository has no version, no changelog and no tags since `v1.7.1` (upstream embersds, 2018, 638 commits ago). Merging a pull request leaves no versioned trace.

## Proposed outcome

Every merge to `main` produces a new version `X.Y.Z` (semantic versioning, no `v` prefix) without anyone acting by hand. The version appears as a git tag, as a GitHub release with notes, as a dated entry in `CHANGELOG.md`, and as the version constant in the code. A pull request states its own impact (patch, minor, major) and its notes in one changelog fragment; it never edits `CHANGELOG.md`.

## Affected users and systems

- Etienne, as maintainer and operator: reads versions and notes, writes one fragment per pull request.
- GitHub Actions: a new release workflow pushes one version commit and one tag to `main` per merge, as `github-actions[bot]`.
- Existing CI (`.github/workflows/ci.yml`): the version commit carries `[skip ci]`, so CI does not run on it.
- Dependabot pull requests: merge without a fragment and get a patch version.
- No player or GM sees a change.

## Constraints

- Personal repository (origin `eirvandelden/cityofbrass`). Minitest, Ruby 4.0.10 through `rv`, Rails 8.
- Source pattern: mvpa.css (`~/Developer/mvpa.css`): the logic of `script/semver/`, `changelog.d/`, `.github/workflows/release.yml`. The layout follows this Rails app instead (see Design).
- Tags are plain `X.Y.Z`, never `vX.Y.Z`.
- No new gems. The library uses the Ruby standard library and the gems already in the bundle.
- Approved permission (playbook rule 13): add the new `.github/workflows/release.yml`. No other deploy file, no migration, no gem, no system tool.
- `main` has no branch protection and no rulesets (checked with `gh api`), so `github-actions[bot]` can push the version commit and tag with `GITHUB_TOKEN`.
- The old tags `v1.7.0` and `v1.7.1` stay; the tag pattern `[0-9]*.[0-9]*.[0-9]*` ignores them.
- No commit on `main` has the subject `Version X.Y.Z` today (checked), so the first run has no old version commit to reconcile.

## In scope

- A versioning library under `lib/versioning/`, ported from mvpa.css's `script/semver` logic: level, version, fragment, bump, shell, repository.
- A rake task `bin/rails versioning:publish` that the release workflow runs.
- A version constant in the code, `CityOfBrass::VERSION`, starting at `1.7.1`.
- `CHANGELOG.md` and `changelog.d/README.md`, which says when to choose patch, minor or major for this app.
- `.github/workflows/release.yml`: on push to `main` and `workflow_dispatch`, one run at a time, `contents: write`, no checks before the version commit.
- This change's own fragment, `level: major`, so the first version is `2.0.0`.
- Tests of the library, the task, the committed fragments and the workflow's safety settings.
- Glossary terms **Version**, **Fragment**, **Level**, **Bump**, **Version commit** and **GitHub release**.

## Out of scope

- mvpa.css's public-surface check (`surface`, `rules`, `snapshot`, `surface_change`, `pull_request`, `surface.yml`, fragment `overrides`): cityofbrass is an app with no public API.
- Showing the version in the UI (footer or elsewhere).
- A PR check that requires a fragment.
- A shared gem for the versioning code.
- Deploy on merge (#165) and the use of the tag as the Kamal deploy version.
- Retagging or deleting `v1.7.0` and `v1.7.1`.
- Tests or other checks inside the release job.
- Turning on `config.autoload_lib`.

## Acceptance criteria

- A merged pull request with a `minor` fragment on top of version `2.0.0` produces version `2.1.0`: a commit "Version 2.1.0" on `main`, a tag `2.1.0`, a GitHub release `2.1.0`, and a `## 2.1.0 - YYYY-MM-DD` entry dated on the day of the run in `CHANGELOG.md` with the fragment's notes. The fragment is gone from `changelog.d/`.
- Two merges, one `minor` and one `major`, published in one run, produce one version: the major one.
- A merged Dependabot pull request without a fragment produces a patch version whose changelog entry holds only the heading.
- A run with nothing merged since the last version publishes nothing and says "nothing to publish".
- The tags `v1.7.0` and `v1.7.1` do not count: with the version constant at `1.7.1` and a `major` fragment, the first version is `2.0.0`.
- A fragment with an unknown level, an unknown section, or a `major` level without numbered `### Upgrading` steps stops the run with a message that names the fragment, and the same fragment fails the pull request's CI.
- The version commit holds only the version file, `CHANGELOG.md` and the removed fragments, and it carries `[skip ci]`.
- The release workflow runs one at a time, pushes the commit and tag atomically from `main`, and gives the write token only to the publish step.
- `bin/rails versioning:publish` on a developer checkout, outside the workflow, refuses to run and touches no git state.

## Decisions

- Source pattern is mvpa.css, not appkit — appkit's tags (`7`, `6`, `7.0.0`) are inconsistent.
- Tags are plain `X.Y.Z`, never `vX.Y.Z` — Etienne's request.
- Type: chore — release tooling; no player or GM sees a change.
- The first version is `2.0.0`: continue from upstream `1.7.1`, and this change's fragment is `major` — semver tells the truth about 638 commits of breaking changes (Rails 5.2 → 8, PostgreSQL → SQLite, Devise → Rails authentication).
- The release job runs no checks — CI on the pull request already guards what merges; a red `main` is rare and a patch release fixes it.
- A merge without a fragment publishes a patch with a heading-only entry — matches mvpa.css and the request that every merge bumps the version.
- The glossary term for a tagged `X.Y.Z` of the code is **Version** — "release" already means Module/Published content in `docs/domain.md`.
- `.github/workflows/release.yml` is approved now — the request itself is a release workflow.
- Delivery: autonomous without Codex — Etienne's choice for this chore.
- Glossary gets Version, Fragment, Level, Bump, Version commit and GitHub release — so the words a PR author, the code and GitHub use are unambiguous.
- Build the Rails-native design, not a copy of `script/semver` — fits the app's lib/, rake and test/lib conventions; one test command.
- Fix the bundler-audit advisories inside this branch, one commit per gem (rack 3.2.9, addressable 2.10.0, crass 1.0.10, image_processing 2.3.1) — the audit is a required delivery check and was red on `main`; Etienne chose this branch over a separate one.
- image_processing 2 needs `ruby-vips` named in the Gemfile; add it with `require: false` and let `mini_magick` leave the lock — the app processes variants with vips only, and Active Storage loads ruby-vips at boot behind a LoadError rescue, so Bundler must not require it: the release job's runner has no libvips.
- Inline RBS signatures are deferred to issue #177 — RuboCop rewrites `#:`, and this change edits no linter config.

## Open questions

None.

## Design

The Rails-native design: a `lib/versioning/` library that ports mvpa.css's `script/semver` logic, run by a `bin/rails versioning:publish` rake task, tested with `ActiveSupport::TestCase` under `test/lib/`. It reuses mvpa.css's logic but not its file layout or class names.

### Domain terms

- **Version** (agreed): a tagged `X.Y.Z` of the cityofbrass code, made by the release workflow on a merge to `main`. Before 2.0.0 the upstream tags carried a `v` prefix. Avoid: release, when it means content: that is a Module or Published entity (see `docs/domain.md`).
- **Fragment** (agreed): one pull request's changelog entry, `changelog.d/<branch-slug>.md`, with a `level` in its front matter and `### Added/Changed/Fixed/Upgrading` sections.
- **Level** (agreed): `patch`, `minor` or `major`. The highest Level among the waiting Fragments picks the next Version.
- **Bump** (agreed): the next Version and its changelog notes, planned from the latest Version and the Fragments. It replaces mvpa.css's `Release` class, whose name collides with content "release".
- **Version commit** (agreed): the commit `Version X.Y.Z` that the workflow pushes to `main` with its tag.
- **GitHub release** (agreed): the object `gh release create` makes for a tag. Always written in full; "release" alone is avoided in code and docs.

### Diagrams

Before: none of these objects exist. `Rakefile` reads `lib/tasks/*.rake` through `Rails.application.load_tasks`. Nothing in `lib/` is autoloaded: `config/application.rb` has no `autoload_lib`, and files in `lib/` load through explicit `require` calls.

```mermaid
classDiagram
  class VersioningTask {
    versioning:publish
  }
  class Repository {
    +publish() Version?
    +reconcile() void
    +latest_version() Version
    +untagged_commits?() bool
  }
  class Shell {
    +call(command) String
  }
  class Fragment {
    +read(path)$ Fragment
    +level() Level
    +sections() Hash
    +upgrading_steps() Array
    +path() String
  }
  class Bump {
    +plan(latest, fragments, date)$ Bump
    +version() Version
    +notes() String
    +consumed() Array
    +stamp_version(source) String
    +stamp_changelog(text) String
  }
  class Version {
    +parse(text)$ Version
    +in_source(source)$ Version
    +bump(level) Version
    +stamp(source) String
  }
  class Level {
    +parse(name)$ Level
    +major?() bool
  }
  VersioningTask --> Repository : publish
  Repository --> Shell : runs git and gh through
  Repository --> Fragment : reads 0..*
  Repository --> Bump : plans 1
  Repository --> Version : parses tags into
  Bump --> Version : holds 1
  Fragment --> Level : declares 1
  Version --> Level : bumps by
```

```mermaid
sequenceDiagram
  participant W as release.yml
  participant T as versioning:publish
  participant R as Repository
  participant S as Shell
  W ->> T : bin/rails versioning:publish (PUBLISH_VERSION=1)
  T ->> R : publish
  R ->> S : git fetch, reset --hard origin/main
  R ->> S : gh release list (reconcile)
  R ->> S : git log, tag --list "[0-9]*.[0-9]*.[0-9]*", ls-files changelog.d
  R ->> R : Bump.plan(latest, fragments, date)
  R ->> S : git rm fragments, stamp VERSION and CHANGELOG, commit "Version X.Y.Z" + [skip ci]
  R ->> S : git push --atomic origin HEAD:main refs/tags/X.Y.Z (3 attempts, rollback)
  R ->> S : gh release create X.Y.Z
  R -->> T : Version or nil
```

CRC cards:

| Class | Responsibility | Collaborators |
|---|---|---|
| `versioning:publish` task | Start one publish run, only when the workflow opts in. | Repository |
| `Repository` | Publish the next Version from this checkout to origin. | Shell, Fragment, Bump, Version |
| `Shell` | Run one command in the checkout, and raise when it fails. | none |
| `Fragment` | Hold one validated changelog fragment. | Level |
| `Bump` | Plan the next Version with its notes. | Version, Fragment, Level |
| `Version` | Represent one `X.Y.Z`. | Level |
| `Level` | Rank patch, minor and major. | none |

mvpa.css's `Stamp` module is gone. Its two jobs move to the objects that own the data: the `VERSION = "X.Y.Z"` literal to `Version.in_source` and `Version#stamp`, the changelog insert to `Bump#stamp_changelog`.

### Signatures

```ruby
# lib/city_of_brass/version.rb — the current Version of the app, stamped by each version commit.
module CityOfBrass
  VERSION = "1.7.1" #: String
end
```

```ruby
# lib/versioning.rb — loads the library with require_relative; lib/ is not on $LOAD_PATH without :environment.
module Versioning; end
```

```ruby
# One of patch, minor or major. Ranked, so max picks the highest.
class Versioning::Level
  include Comparable
  #: (String?) -> Level      raises Fragment::Invalid on an unknown name
  def self.parse(name)
  #: (Level) -> Integer
  def <=>(other)
  #: () -> bool
  def major?
  #: () -> String
  def to_s
end

# One X.Y.Z. It bumps itself and reads and writes its Ruby VERSION literal.
class Versioning::Version
  include Comparable
  PATTERN = /\A(\d+)\.(\d+)\.(\d+)\z/   # "v1.7.1" never matches
  #: (String) -> Version      raises ArgumentError when the text is not X.Y.Z
  def self.parse(text)
  #: (String) -> Version      reads VERSION = "X.Y.Z" from Ruby source
  def self.in_source(source)
  #: (Level) -> Version
  def bump(level)
  #: (String) -> String       the source with this Version in its VERSION literal
  def stamp(source)
  #: (Version) -> Integer
  def <=>(other)
  #: () -> String
  def to_s
end

# One pull request's changelog fragment. It validates itself when it is read.
class Versioning::Fragment
  class Invalid < StandardError; end
  SECTIONS = %w[Added Changed Fixed Upgrading].freeze
  #: (String) -> Fragment     raises Invalid, naming the path; a Level.parse error is re-raised with the "<path>: " prefix
  def self.read(path)
  #: () -> Level
  def level
  #: () -> Hash[String, String]
  def sections
  #: () -> Array[String]      each numbered ### Upgrading step, with its indented continuation lines
  def upgrading_steps
  #: () -> String
  def path
end

# The next Version and its changelog notes. Pure: it calls no git and reads no clock.
class Versioning::Bump
  ORDER = %w[Added Changed Fixed].freeze
  #: (latest: Version, fragments: Array[Fragment], date: Date) -> Bump
  def self.plan(latest:, fragments:, date:)
  #: () -> Version
  def version
  #: () -> String             "## X.Y.Z - YYYY-MM-DD" plus the sections; only the heading when there is no fragment
  def notes
  #: () -> Array[String]
  def consumed
  #: (String) -> String       the version file source with the planned Version in its VERSION literal
  def stamp_version(source)
  #: (String) -> String       CHANGELOG.md with the notes before the first "## <digit>" heading; refuses a heading that exists
  def stamp_changelog(text)
end

# Runs one command in a directory and returns its output. Raises when the command fails.
class Versioning::Shell
  class Failed < StandardError; end
  #: (?String) -> void
  def initialize(root = Dir.pwd)
  #: (Array[String]) -> String
  def call(command)
end

# Publishes the next Version from this checkout to origin. It makes every git and gh call.
class Versioning::Repository
  ATTEMPTS = 3
  TAGS = "[0-9]*.[0-9]*.[0-9]*".freeze          # ignores v1.7.0 and v1.7.1
  SUBJECT = /\AVersion (\d+\.\d+\.\d+)\z/
  FRAGMENTS = "changelog.d".freeze
  VERSION_PATH = "lib/city_of_brass/version.rb".freeze
  CHANGELOG_PATH = "CHANGELOG.md".freeze
  #: (?root: String, ?branch: String, ?runner: Shell, ?clock: ^() -> Date) -> void
  def initialize(root: Dir.pwd, branch: "main", runner: Shell.new(root), clock: -> { Date.current })
  #: () -> Version?           the published Version, or nil when main has no untagged commit
  def publish
  #: () -> void               tags the version commits after the newest one with a GitHub release, then makes their GitHub releases
  def reconcile
  #: () -> Version            the max of the version file in the checkout (Version.in_source of VERSION_PATH) and the X.Y.Z tags; raises when the file does not parse
  def latest_version
  #: () -> bool
  def untagged_commits?
end
```

`lib/tasks/versioning.rake`:

```ruby
namespace :versioning do
  desc "Publish the next Version from changelog.d (release workflow only)"
  task publish: :environment do # Rails/RakeEnvironment requires the prerequisite; nothing here queries the database
    abort "versioning:publish runs only in the release workflow" unless ENV["PUBLISH_VERSION"] == "1"
    require "versioning"
    version = Versioning::Repository.new(root: Rails.root.to_s).publish
    puts(version ? "published #{version}" : "nothing to publish")
  end
end
```

Ported from mvpa.css with the same behaviour, private on `Repository`: refresh, published, repair, create the GitHub release, section, attempt, commit, verify the commit, atomic push, rollback. Dropped: `CHECKS`, `overrides`, `Rules`, `Snapshot`, `SurfaceChange`, `PullRequest`, `surface`.

Not checked: cityofbrass declined Steep and rbs_rails (neither is in the Gemfile).

### Complexity

- No database queries. The task depends on `:environment` (RuboCop's `Rails/RakeEnvironment` requires it), so the app boots, but Active Record connects lazily and nothing in the publish path queries it.
- Boot cost: one full app boot in the test environment (`RAILS_ENV=test`, as CI's test job boots it, with no secrets needed), cold, without bootsnap. The test environment never eager-loads (`config.eager_load = false`), so the boot loads only what the task touches. Measure at implement time with `time bin/rails -T versioning`.
- The release job installs the whole bundle (`install-gems: true`), native gems included: minutes on a cache miss, seconds on a hit.
- One publish attempt runs about 14 + F subprocesses, F being the number of waiting fragments (one `git log --diff-filter=A` each, to sort them). A rejected attempt adds one `git ls-remote --tags origin` for its rollback, whatever the number of tags. At most 3 attempts. Reconcile adds about 3 per version commit that lacks a GitHub release.
- `git log` reads every commit subject once per attempt: linear in the commit count, milliseconds for this history.

### Invariants

1. A Version tag is plain `X.Y.Z`; `v1.7.0` and `v1.7.1` never count. Enforced by `Repository::TAGS` and `Version::PATTERN`.
2. The next Version is greater than the version in the checkout's `lib/city_of_brass/version.rb` and every `X.Y.Z` tag. Enforced by `latest_version` (a max over the file read after the reset, never the loaded constant) and `bump`. An unreadable version file stops the run instead of yielding nil.
3. A merge with no fragment publishes a patch whose notes hold only the heading. Enforced by `Bump.plan` and `Bump#notes`.
4. A `major` Fragment has numbered `### Upgrading` steps; a lower Level has none. Enforced by `Fragment.read`.
5. Every Fragment on `main` is valid. Enforced in PR CI by the changelog fragments test.
6. A version commit holds only `VERSION_PATH`, `CHANGELOG_PATH` and removed fragments. Enforced by the commit check in `Repository`.
7. Branch and tag reach origin together or not at all. Enforced by `git push --atomic` and rollback.
8. Every version commit ends with a tag and a GitHub release. Enforced by `reconcile` at the start of each attempt.
9. One publish at a time; the write token reaches only the publish step; the checkout keeps no credentials. Enforced by `release.yml`.
10. `versioning:publish` never fetches or resets a checkout unless `PUBLISH_VERSION=1`. Enforced by the guard in the task.

### Alternatives

- **Rails-native** (chosen by Etienne): described above. It costs a full bundle install per release, a dependency on the whole app loading, a `PUBLISH_VERSION` guard, and hand-made diffs for later mvpa.css fixes.
- **Trimmed copy** (rejected): mvpa.css's generic `script/semver` files copied as a stdlib script with no Rails boot, the surface files dropped, the tests ported to `ActiveSupport::TestCase`. Claude recommended it for the cheap release job and plain-diff copies of mvpa.css fixes.
- **Faithful copy** (rejected): every mvpa.css file byte-for-byte, about 130 lines of inert code, and nested `.rubocop.yml` files that §7a forbids.

## Design decisions

- The version constant is `CityOfBrass::VERSION` in `lib/city_of_brass/version.rb`, the pattern of `engines/*/lib/*/version.rb`. Nothing requires it at runtime. If `autoload_lib` is turned on later, `city_of_brass` and `versioning` need a look: Zeitwerk would expect `CityOfBrass::Version` in that file.
- The rake namespace is `versioning:`, not `version:`: `bin/rails version` is a built-in Rails command that prints the Rails version, and a separate namespace reads clearly beside it. (Rails 8.1 does route `version:publish` to rake, so this is clarity, not a bug fix.) A subprocess test proves `bin/rails versioning:publish` reaches the guard; it runs in the real checkout, so it passes `{ "PUBLISH_VERSION" => nil }` explicitly and can never run `git reset --hard` there.
- The commit subject is `Version X.Y.Z`, matching the glossary term; the workflow file keeps the approved name `release.yml`.
- `CHANGELOG.md` starts with a real `## 1.7.1 - 2018-03-06` entry (the date of tag `v1.7.1`) that names the last upstream version, so `Bump#stamp_changelog` always has a heading to insert before.
- `changelog.d/README.md` says when to choose each Level for an app: `major` when an operator must act on upgrade (a manual data step, a new or renamed setting or secret, a removed game system or URL); `minor` for a new capability; `patch` for a fix, a dependency bump and anything else.
- This change's own fragment (`changelog.d/release-on-merge.md`) is `level: major`, with `### Added` for versions and the changelog, and `### Upgrading` steps: tags drop the `v` prefix from 2.0.0 on; read the version from `CityOfBrass::VERSION` or the tag; every pull request adds a fragment.
- The git fixture lives in `test/test_helpers/git_repository_test_helper.rb`, which `test_helper.rb` already loads.

- Departure found at implement time: the repository's RuboCop config autocorrects the inline RBS signature `#:` to `# :` (`Layout/LeadingCommentSpace`), which breaks it, and the plan forbids a linter config edit. The new code carries no `#:` signatures. Steep is not used here, so nothing reads them.

## Integration points

- GitHub Actions: `release.yml` on push to `main` and `workflow_dispatch`; `GITHUB_TOKEN` with `contents: write`; `gh release list` and `gh release create`.
- `ci.yml`: unchanged. Its `bin/rails test` picks up `test/lib/versioning/` and the other new tests. The version commit's `[skip ci]` skips it.
- Dependabot: its `github-actions` updates also cover `release.yml`.
- `Rakefile` and `lib/tasks/`: one new task file.
- #165 (deploy on merge): untouched.

## Files that change

- `lib/city_of_brass/version.rb` — new, `VERSION = "1.7.1"`.
- `lib/versioning.rb`, `lib/versioning/{level,version,fragment,bump,shell,repository}.rb` — new, ported from mvpa.css.
- `lib/tasks/versioning.rake` — new task, guarded by `PUBLISH_VERSION`.
- `.github/workflows/release.yml` — new: name `Release`; push to `main` and `workflow_dispatch`; concurrency group `release`, `cancel-in-progress: false`; `contents: write`; checkout `ref: main`, `fetch-depth: 0`, `fetch-tags: true`, `persist-credentials: false`; setup-rv pinned to a commit SHA, `install-gems: true`; bot author step; publish step with step-level `GH_TOKEN`, `PUBLISH_VERSION: "1"` and `RAILS_ENV: test` that sets the remote URL and runs `bin/rails versioning:publish`.
- `CHANGELOG.md` — new, with the `1.7.1` entry and a note on the old `v` tags.
- `changelog.d/README.md` — new, from mvpa.css without the `overrides` paragraph, with the Level guidance for an app.
- `changelog.d/release-on-merge.md` — this change's `major` fragment.
- `test/test_helpers/git_repository_test_helper.rb` — new, ported from mvpa.css's `GitFixture`, with a recording fake for `gh`; starts with `require "versioning"` (`lib/` is on `$LOAD_PATH`, nothing autoloads it); seeds `lib/city_of_brass/version.rb` at `1.7.1`.
- `test/lib/versioning/{level,version,fragment,bump,repository}_test.rb` — new, ported from mvpa.css as `ActiveSupport::TestCase`.
- `test/lib/versioning/publish_acceptance_test.rb` — new walking skeleton.
- `test/lib/versioning/version_file_test.rb` — new, ported from mvpa.css: the committed version file parses.
- `test/lib/release_workflow_test.rb` — new, the mvpa.css workflow assertions without the surface one, in the style of `test/lib/ci_workflow_test.rb`, plus `PUBLISH_VERSION` only on the publish step.
- `test/lib/tasks/versioning_task_test.rb` — new, through `TaskDefinitions.read_once`. It calls `Rake::Task["versioning:publish"].execute` inside `assert_raises(SystemExit)` (`invoke` runs a task once per process), unsets and restores `ENV["PUBLISH_VERSION"]`, and checks `git rev-parse HEAD` and `git status --porcelain` are unchanged.
- `test/lib/changelog_fragments_test.rb` — new: every `.md` that `git ls-files changelog.d` lists, nested and dotfiles included, except `changelog.d/README.md`, reads (the same set `Repository` lists), and the README does not start with front matter.
- `GLOSSARY.md` — the six agreed terms. The plan stage commits them on acceptance (`docs: glossary terms for release-on-merge`), before implement starts; implement does not touch it.

## Order of work

1. Write `test/lib/versioning/publish_acceptance_test.rb` (seed `1.7.1`, tags `v1.7.0` and `v1.7.1`, one `major` fragment merged → commit `Version 2.0.0`, tag `2.0.0`, GitHub release `2.0.0`, `v` tags unchanged), run it, watch it fail.
2. `Level` and `Version` with their unit tests.
3. `Fragment` and `Bump` with their unit tests.
4. `Shell`, `Repository`, the git test helper and the repository tests; add `lib/city_of_brass/version.rb` and `CHANGELOG.md`; the acceptance test goes green.
5. `lib/tasks/versioning.rake` with the task test.
6. `release.yml` with the workflow test.
7. `changelog.d/README.md`, this change's fragment and the changelog fragments test.
8. Run `bin/rails test test/lib/versioning`, then `bin/rails test`, `bundle exec rubocop`, Brakeman and Bundler Audit.
9. Run `PUBLISH_VERSION=1 RAILS_ENV=test bin/rails versioning:publish` in a throwaway clone with a local bare origin and a fake `gh` on `PATH`, and record what it pushed and that no database file was created or opened.

## Risks

- The release workflow pushes to `main` with `GITHUB_TOKEN`. Branch protection or a ruleset added later breaks it; `main` has none today.
- Publishing depends on the whole app booting in the test environment: a gem that fails to install, an initializer or an engine `.rake` file that raises blocks every version. PR CI boots the same app in the same environment, but its test job installs libvips and the release job does not; `ruby-vips` is `require: false` so boot tolerates the missing library, and a test boots the app with libvips simulated absent. The step 9 dry run records that publish opens no database file.
- A slow release job on a gem cache miss (native gems such as sqlite3 and nokogiri).
- A visible `versioning:publish` task runs `git reset --hard`; the `PUBLISH_VERSION` guard protects a developer checkout, and every test that runs the task in the real checkout unsets `PUBLISH_VERSION` explicitly.
- An invalid fragment that reaches `main` blocks every version until it is fixed. The changelog fragments test in PR CI guards the usual path.
- A red `main` still gets a version (agreed: no checks in the release job).
- A later mvpa.css fix arrives as a hand-made port, not a file copy.
- A git hook that exports `GIT_DIR` would point the git-fixture tests at the wrong repository; the helper unsets it.
- The first run on `main` is the only proof against real GitHub. The local dry run in step 9 narrows that gap.

## Proof

- A `major` fragment on top of `1.7.1`, with `v1.7.0` and `v1.7.1` tags present, publishes `2.0.0` (commit, tag, GitHub release, changelog entry) and leaves the `v` tags → `test/lib/versioning/publish_acceptance_test.rb` `the first merge publishes 2.0.0 past the v tags`
- A `minor` fragment on top of `2.0.0` publishes `2.1.0` and removes the fragment → `test/lib/versioning/repository_test.rb` `a minor fragment publishes the next minor version and removes the fragment`
- Two merges, `minor` and `major`, in one run produce one major version → `test/lib/versioning/publish_acceptance_test.rb` `two fragments publish one major version`
- A merge without a fragment publishes a patch with a heading-only entry → `test/lib/versioning/bump_test.rb` `no fragment plans a patch with only the heading`
- Nothing merged since the last version publishes nothing → `test/lib/versioning/repository_test.rb` `a run with nothing merged publishes nothing`
- An unknown level, a missing level, an unknown section, or a `major` without numbered Upgrading steps stops the run and names the fragment → `test/lib/versioning/fragment_test.rb` `refuses an unknown level`, `refuses a missing level`, `refuses an unknown section`, `refuses a major fragment without upgrading steps` (each asserts the message holds the fragment's path)
- The same bad fragment fails PR CI → `test/lib/changelog_fragments_test.rb` `every committed fragment reads`, `the readme is not a fragment`
- The version commit holds only the version file, `CHANGELOG.md` and removed fragments, and carries `[skip ci]` → `test/lib/versioning/repository_test.rb` `the version commit holds only the stamped paths`, `the version commit skips ci`
- The workflow runs one at a time, pushes atomically from `main`, and gives the token and `PUBLISH_VERSION` only to the publish step → `test/lib/release_workflow_test.rb` (each assertion)
- `versioning:publish` outside the workflow refuses and touches no git state → `test/lib/tasks/versioning_task_test.rb` `refuses without PUBLISH_VERSION and runs no git`
- Invariant: the app boots for the task without libvips, as on the release job's runner → `test/lib/tasks/versioning_task_test.rb` `the app boots for the task without libvips, which the release job does not install`
- Invariant: `bin/rails versioning:publish`, run with `PUBLISH_VERSION` unset, reaches the guard → `test/lib/tasks/versioning_task_test.rb` `the command reaches the guard`
- Invariant: the committed `lib/city_of_brass/version.rb` holds a version `Version.in_source` reads → `test/lib/versioning/version_file_test.rb` `the version file holds a plain version`
- Invariant: tags with a `v` prefix never count → `test/lib/versioning/version_test.rb` `refuses a v prefix`, and the acceptance test above
- Invariant: the next Version exceeds the version file and every tag → `test/lib/versioning/repository_test.rb` `the latest version is the max of the version file and the tags`, `an unreadable version file stops the run`
- Invariant: every version commit ends with a tag and a GitHub release → `test/lib/versioning/repository_test.rb` `reconcile tags a missed version commit and makes its GitHub release`
- The task works end to end outside the test fixture and opens no database file → check: step 9's dry run, recorded with `delivery-evidence record --kind check`

Per changed file, the unit tests expected:
- `lib/versioning/level.rb`: `parse refuses an unknown level`, `max picks major`.
- `lib/versioning/version.rb`: `parse reads X.Y.Z`, `refuses a v prefix`, `bump raises each level`, `in_source reads the VERSION literal`, `stamp rewrites the VERSION literal`, `compares versions`.
- `lib/versioning/fragment.rb`: the mvpa.css fragment cases without the overrides cases, plus `refuses an empty section`.
- `lib/versioning/bump.rb`: `plan bumps by the highest level`, `notes order Added Changed Fixed`, `notes number the upgrading steps`, `no fragment plans a patch with only the heading`, `stamp_changelog inserts before the newest entry`, `stamp_changelog refuses a heading that exists`.
- `lib/versioning/shell.rb`: `call returns the output`, `call raises Failed when the command fails`.
- `lib/versioning/repository.rb`: the mvpa.css repository cases with cityofbrass paths and the `Version X.Y.Z` subject, plus `a fragment with a non-ASCII file name is read and removed` (git lists paths NUL-separated, unquoted); no failing-checks case, since there are no checks.

Test setup: a temp directory with a bare `origin.git` and a clone, real git, and a recording fake for `gh`, as in mvpa.css's `GitFixture`. The fixtures that `test_helper.rb` loads for every `ActiveSupport::TestCase` are unused here.

---
Domain skills applied: software-design, glossary, diagrams, rails-testing, rails-architecture (no service objects; plain domain objects), dependencies (no new gems), ruby-style.

## Critique

### Round 1 (fresh Claude, opus)

- The rake task without `:environment` fails RuboCop's `Rails/RakeEnvironment`, and no disable comment or config edit is allowed → fixed (task depends on `:environment`; workflow sets `RAILS_ENV: test`; invariant 11 and its proof line removed; Complexity and Risks updated; the dry run records that no database file opens)
- The reason for the `versioning:` namespace is wrong: Rails 8.1 routes `version:publish` to rake → fixed (reason restated as clarity; the subprocess test is renamed and passes `PUBLISH_VERSION` as nil)
- `latest_version` must read the version file in the checkout, not the loaded constant, and must not return nil → fixed (reads `Version.in_source` of the file after the reset; raises on an unreadable file; `version_file_test.rb` added)
- An unknown or missing level gives an error without the fragment path, which breaks an acceptance criterion → fixed (`Fragment.read` re-raises with the path prefix; tests assert the path for unknown and missing level and unknown section)
- The changelog fragments test must skip `changelog.d/README.md` → fixed (same set as `Repository`; a readme-is-not-a-fragment test added)
- The plan does not say who loads the library in the test process → fixed (the git test helper starts with `require "versioning"`)
- The task test runs the task once and does not handle `abort` → fixed (`execute` inside an `assert_raises` for `SystemExit`, ENV unset and restored, git state compared)
- Order of work leaves out `GLOSSARY.md` → fixed (the plan stage commits the terms on acceptance; implement does not touch it)
