# Plan: Upgrade rubocop-eirvandelden to 1.0.0

Author: Claude (for Etienne van Delden). Status: accepted (2026-12-21). Type: chore. Delivery: autonomous. Codex: no.

Revision 2 (2026-12-21): Etienne folded the gems with open security advisories into this change (see `## Decisions`). Steps 1 to 7 of `## Order of work` are done and committed; steps 8 to 17 are new. No gem changes until Etienne accepts this revision.

## Problem

City of Brass pins `rubocop-eirvandelden` at revision `b9885e72` (gem version 0.1.0). Under that config a `#:` RBS inline signature fails `Layout/LeadingCommentSpace` ("Missing space after `#`"). The coming release-on-merge change copies scripts from appkit byte for byte, and those scripts carry `#:` signatures on their public methods. Today those copies cannot pass this repository's RuboCop.

A fresh `bundle exec bundler-audit check --update` also fails on `origin/main`'s `Gemfile.lock` (measured 2026-12-21): 28 advisories in seven gems. Two are Critical, both in `image_processing 1.14.0` (GHSA-jm85-wxjw-3vv5, GHSA-v99p-m5vm-fqqc). The others are in `rack 3.2.8` (5, one High), `addressable 2.9.2` (15), `action_text-trix 2.1.19` (2, one High), `crass 1.0.8` (2), `jwt 3.3.0` (1) and `omniauth 2.3.1` (1). The delivery of this branch records a failed audit until they are fixed.

## Proposed outcome

The repository lints with `rubocop-eirvandelden` 1.0.0 (upstream `main`, revision `66bb976` at the time of writing). A `#:` signature above a `def` passes RuboCop. Every public method, `attr_*`, and `Data`/`Struct` attribute outside `test/` carries the signature or type that 1.0.0 demands, so `bundle exec rubocop` reports no offenses.

A fresh `bundler-audit check --update` reports `No vulnerabilities found`. Each of the seven gems moves to a fixed release within its current major, the image_processing major excepted, one commit per gem. Application behaviour does not change, except that image_processing 2 no longer sharpens a variant after resize, so gallery thumbnails and rich-text image previews can look slightly softer.

## Affected users and systems

- Developers and agents that lint this repository: the lefthook pre-commit RuboCop job and the CI job `Lint Ruby (RuboCop)` in `.github/workflows/ci.yml`.
- The release-on-merge change that follows this one: it depends on this upgrade being merged first.
- End users of cityofbrass.io, through the runtime gems: every request passes through `rack`; gallery thumbnails (`:thumb`, `:medium`) and rich-text image previews (`app/views/active_storage/blobs/_blob.html.erb`, `resize_to_limit` 1024 × 768 or 800 × 600, in `Message`, `Resident`, `Rulebuilder::Item` and `Rulebuilder::Rule`) come from `image_processing`; rich text uses `action_text-trix`; the Active Play virtual table token uses `jwt` (`Activeplay::VirtualTablesController#set_token`, a `before_action` on `show` and `new_token`). `addressable` and `crass` come in through Capybara, Ferrum and Loofah. `omniauth` sits in the `Gemfile`, but nothing configures or calls it.

## Constraints

- Ruby 4.0.10 (`.ruby-version`) meets the gem's `required_ruby_version >= 4.0`. RuboCop 1.92.2 (locked) meets its `rubocop ~> 1.92`.
- Personal gems stay referenced from GitHub with no version restriction (`dependencies` skill). The `rubocop-eirvandelden` `Gemfile` line does not change; only `Gemfile.lock` moves to the new revision.
- The only `Gemfile` changes: the `image_processing` constraint moves from `"~> 1.2"` to `"~> 2.3"` (major.minor, no upper bound, as the `dependencies` skill says), and an unconstrained `gem "ruby-vips"` line follows it. Etienne approved both on 2026-12-21 (see `## Decisions`).
- Each advisory gem moves with `bundle update <gem> --conservative`, never a plain `bundle update`; `jwt` moves with `bundle update jwt --patch --conservative`, so it stays on its 3.3 line; `image_processing` moves with `bundle update image_processing ruby-vips mini_magick --conservative` after its `Gemfile` edit. Never skip a major: image_processing 1 → 2 is one major.
- Never add a `rubocop:disable` comment, a `# rbs_inline: disabled` comment, or an edit to `.rubocop.yml` or `.rubocop_todo.yml` to pass lint.
- Never regenerate `.rubocop_todo.yml`.
- Install gems with `bi`, never `bundle install`.
- Use `bundle update rubocop-eirvandelden --conservative`, never a plain `bundle update`.
- Approved permissions (brainstorm, 2026-12-20): the upgrade of `rubocop-eirvandelden` itself. Besides that, only the following is approved under playbook rules 8, 9, 11, 12 or 13: the two transitive development gems the upgrade adds, `rubocop-rbs_inline 2.0.0` (the plugin that runs the `Style/RbsInline/*` cops) and `rbs-inline 0.14.0` (its `#:` parser), approved by Etienne on 2026-12-20 (see `## Decisions`). Etienne approved the advisory gem upgrades, the image_processing major, the direct `ruby-vips` line and the removal of `mini_magick` on 2026-12-21 (see `## Decisions`). No other upgrade is a major: rack, addressable, action_text-trix, crass, jwt and omniauth stay within their current major. Only `jwt` and `omniauth` cross a minor that is not needed for the fix; `jwt` is held to its 3.3 line with `--patch`. `omniauth`'s advisory is fixed only from 2.4.3.
- `Layout/LineLength` stays at 120 characters; a long signature wraps or is shortened, never excluded.

## In scope

- Move `Gemfile.lock` to the current `rubocop-eirvandelden` revision (1.0.0 plus the Unreleased entries on `main`). A dry run (`bundle lock --update rubocop-eirvandelden --conservative` into a scratch lockfile) showed the only lockfile changes: the revision and version, `rubocop (~> 1.92)`, and the new gems `rubocop-rbs_inline 2.0.0` and `rbs-inline 0.14.0`.
- Add a `#:` method type signature above every public method and a `#:` type after every `attr_*` that 1.0.0 flags: 927 `Style/RbsInline/MissingTypeAnnotation` offenses in 206 files (measured on 2026-12-20).
- Add `#:` attribute types to the `Data.define`/`Struct.new` members: 17 `MissingDataClassAnnotation` and 7 `MissingStructClassAnnotation` offenses in `encounter_difficulty.rb`, `monster_buildable/value.rb`, `monster_stats.rb`, `monster_target.rb` and `lib/core_rules/rulebook.rb`.
- Move the methods out of the two block forms (`DataDefineWithBlock` in `Entitybuilder::Entity::MonsterBuildable::Value`, `StructNewWithBlock` in `CoreRules::Rulebook`) into a class body that subclasses the `Data.define`/`Struct.new` call, the form `MonsterTarget`, `MonsterStats` and `EncounterDifficulty` already use.
- A unit test for `CoreRules::Rulebook`, which has none today, before its block moves.
- Upgrade the seven gems with advisories, one commit per gem, to the versions a dry run resolved on 2026-12-21 (each `bundle lock --update <gem> --conservative` into a scratch lockfile; the image_processing run used a scratch copy of the `Gemfile`). Every change except image_processing touches `Gemfile.lock` only and names one gem: `rack` 3.2.8 → 3.2.9, `addressable` 2.9.2 → 2.10.0, `action_text-trix` 2.1.19 → 2.1.21, `crass` 1.0.8 → 1.0.10, `jwt` 3.3.0 → 3.3.2 (with `--patch`), `omniauth` 2.3.1 → 2.4.3. `image_processing` 1.14.0 → 2.3.1 also changes the `Gemfile` (Constraints), keeps `ruby-vips 2.3.0` as a direct dependency, and drops `mini_magick 5.4.0`, which nothing else requires. All seven together, audited from the scratch lockfile, report `No vulnerabilities found`.
- A visual check of gallery thumbnails and rich-text image previews under image_processing 2.
- `test/models/gallery/variant_formats_test.rb`: a JPEG and a GIF fixture, each 600 × 450, process `:thumb` and `:medium` within their limits. Written and green before any gem moves.
- `test/integration/activeplay_virtual_table_token_test.rb`: `new_token` with a 32-byte `ACTIVEPLAY_SECRET` returns a token that decodes with that secret and `HS256`. Written and green before `jwt` moves.

## Out of scope

- Adding Steep, `rbs_rails` or an `rbs_collection.yaml`. The signatures are parsed by RuboCop and checked by nobody else.
- Fixing the 1431 lines of existing exclusions in `.rubocop_todo.yml`.
- Upgrading any gem not named in `## In scope`, including `rubocop` and its other plugins, and `rack`'s 3.2 line beyond the release that fixes the advisories.
- The order-dependent nl-locale test failures (seed 60392 on this branch). They have their own branch, `fix-locale-test-leak` (Etienne, 2026-12-21).
- The untracked `bin/ci` in the worktree. It predates this change, and no step stages it: every step stages files by path, never with `git add .` or `git commit -a`.
- Restoring sharpening after resize under image_processing 2. If the visual check shows a thumbnail that is clearly worse, it becomes a question for Etienne, not a variant change in this branch.
- The release-on-merge change and the appkit scripts it copies.
- Enabling YARD cops (1.0.0 turns them off by default; the repository never documented with YARD).
- Any behaviour change beyond the new defaults of image_processing 2, including the unescaped interpolation in `ApplicationHelper#tooltip_helper`. Orthogonal findings go to a separate branch.

## Acceptance criteria

- `Gemfile.lock` resolves `rubocop-eirvandelden (1.0.0)` from `https://github.com/eirvandelden/rubocop-eirvandelden.git` at the upstream `main` revision the implementer fetched. The `Gemfile` diff holds only the `image_processing` constraint and the new `ruby-vips` line.
- `bundle exec bundler-audit check --update` reports `No vulnerabilities found`.
- Each advisory gem has its own commit, and that commit's `Gemfile.lock` diff names only that gem (plus `mini_magick` and `ruby-vips` in the image_processing commit).
- A JPEG, a PNG and a GIF uploaded to the gallery each render a `:thumb` no larger than 200 × 200 and a `:medium` no larger than 400 × 400, on the image page and in the image list. A JPEG in a rich-text message renders a preview no larger than 1024 × 768.
- A virtual table token from `new_token` still decodes with the same secret and `HS256`, and carries the same payload keys.
- A Ruby file with `#: (String) -> String` directly above a public `def` passes `bundle exec rubocop` with no offense.
- `bundle exec rubocop --parallel` on the whole repository reports `no offenses detected`.
- The branch diff holds no `rubocop:disable`, no `rbs_inline: disabled` and no change to `.rubocop.yml` or `.rubocop_todo.yml`.
- A rulebook whose JSON says `"active": "true"` is active; one that says `"active": "false"` or omits it is not. The same holds for `stock` and `d20_system`.
- A rulebook is still built from keywords (`CoreRules::Rulebook.keyword_init?` is true), and a rulebook's `license` is still the JSON object, for example `{ "label" => "OGL", "core_faq" => "…" }`, or nil.
- A monster builder value that the user edited still needs manual revision; one the user did not edit does not.
- `bin/rails test` passes, the same as on `main`.

## Decisions

- Upgrade the rubocop-eirvandelden pin to its current major, in its own PR merged before the release-on-merge change — so appkit's `#:` RBS comments pass this repository's RuboCop and the copied scripts stay byte for byte (Etienne, brainstorm 2026-12-20).
- Type chore, slug `upgrade-rubocop-eirvandelden`; delivery autonomous, Codex no — a fresh Claude critic reads the plan (Etienne, brainstorm 2026-12-20).
- Fix every new offense in the code, including the `#:` signatures the new config demands on public methods; never add a disable comment or a linter config edit to pass (Etienne, brainstorm 2026-12-20).
- Read rubocop-eirvandelden's CHANGELOG upgrading steps for every major between the pinned and the new version (Etienne, brainstorm 2026-12-20). Done: the CHANGELOG has no "Upgrading" heading; the only step is the 1.0.0 **Breaking** entry ("Projects fail lint until they annotate"), which this plan carries out. 0.1.0 → 1.0.0 is one major, so no major is skipped.
- Any other added, removed or major-upgraded dependency needs Etienne's approval (Etienne, brainstorm 2026-12-20). Applied to `rubocop-rbs_inline` and `rbs-inline` in the next line.
- Etienne (2026-12-20) approves the development gems `rubocop-rbs_inline 2.0.0` and `rbs-inline 0.14.0` for the rubocop-eirvandelden 1.0.0 upgrade — they come with that upgrade, which requires them (no other reason given).
- Etienne (2026-12-20) approves the typing default: `untyped` unless the code proves a type — no reason given.
- Etienne (2026-12-21) folds the advisory gems into this upgrade: rack, addressable, image_processing, action_text-trix, crass, jwt and omniauth, one commit per gem, until a fresh bundler-audit is green — the audit failed on main's lockfile and blocked this delivery.
- Etienne (2026-12-21): the order-dependent nl-locale failures get their own branch, `fix-locale-test-leak`. If CI goes red on them, report it with the run URL and seed; never retry blindly and never skip a test — they predate this change.
- Etienne (2026-12-21) approves the major upgrade of `image_processing` from 1.14.0 to 2.3.1, with the `Gemfile` constraint changed from `"~> 1.2"` to `"~> 2.3"` — both Critical advisories are fixed only in 2.x (GHSA-v99p-m5vm-fqqc from 2.0.1, GHSA-jm85-wxjw-3vv5 from 2.0.3).
- Etienne (2026-12-21) approves adding `gem "ruby-vips"` to the `Gemfile` as a direct dependency — image_processing 2 no longer brings it in, and every environment uses the `:vips` variant processor.
- Etienne (2026-12-21) approves removing `mini_magick 5.4.0` from `Gemfile.lock` — only image_processing 1.x required it, and no code uses it.

## Open questions

None.

## Design

### Domain terms

No glossary term is touched, and no avoided word is used. Two working terms, used only in this plan:

- **Signature**: a `#:` RBS method type comment directly above a `def` (or after an `attr_*`). Only RuboCop parses it in this project.
- **Attribute type**: a trailing `#: Type` after one `Data.define` or `Struct.new` member.

### Diagrams

Lint configuration, before and after. Only the gem revision behind the first box changes.

```mermaid
flowchart LR
  R[".rubocop.yml"] --> G["rubocop-eirvandelden\nconfig/default.yml + config/rails.yml\n0.1.0 → 1.0.0"]
  R --> T[".rubocop_todo.yml\n(unchanged)"]
  G --> P["plugins: minitest, obsession, packaging,\nperformance, rails, rspec, yard\n+ rbs_inline (new)"]
```

The two block-defined value classes, after the change:

```mermaid
classDiagram
  class Value["Entitybuilder::Entity::MonsterBuildable::Value"] {
    target MonsterTarget
    stored (Integer | String)?
    calculated (Integer | String)?
    edited bool
    needs_manual_revision?() bool
  }
  class Rulebook["CoreRules::Rulebook"] {
    slug, name, active, stock, d20_system, default_dice : String?
    license Hash~String, String~?
    active?() bool
    stock?() bool
    d20_system?() bool
  }
  Data <|-- Value
  Struct <|-- Rulebook
```

### Signatures

The two block forms become a class that subclasses the `Data.define`/`Struct.new` call, the form `MonsterTarget`, `MonsterStats` and `EncounterDifficulty` already use. The constant name, members, `keyword_init: true` and predicates stay the same; each method body moves unchanged.

```ruby
# One builder number as the builder page shows it: stored, calculated, and whether they differ.
class Value < Data.define(
  :target,      #: MonsterTarget
  :stored,      #: (Integer | String)?
  :calculated,  #: (Integer | String)?
  :edited       #: bool
)
  #: () -> bool
  def needs_manual_revision? = edited
end
```

```ruby
# One rulebook from config/core_rules, as its JSON file describes it.
class Rulebook < Struct.new(
  :slug,          #: String?
  :name,          #: String?
  :active,        #: String?
  :stock,         #: String?
  :d20_system,    #: String?
  :default_dice,  #: String?
  :license,       #: Hash[String, String]?
  keyword_init: true
)
  #: () -> bool
  def active? = active == "true"

  #: () -> bool
  def stock? = stock == "true"

  #: () -> bool
  def d20_system? = d20_system == "true"
end
```

The member types come from `config/core_rules/*.json` (checked 2026-12-20): every rulebook stores the first six fields as JSON strings; `license` is an object of string values (`label`, `core_faq`, `attribution`) in 9 files and missing in 2. Exactly these two snippets were linted under the 1.0.0 config on 2026-12-20 (via `--stdin`, outside the worktree) and pass once the attribute types are aligned; `Style/RbsInline/DataClassCommentAlignment` and `StructClassCommentAlignment` demand the alignment. `MonsterTarget`, `MonsterStats` and `EncounterDifficulty` split their member list over lines the same way.

Typing convention for the ~930 method signatures. Write only a type the method body, the schema or the JSON source proves on sight; a wrong type is worse than `untyped`, because nothing checks it.

- Parameters keep the exact arity inside the parentheses: `untyped`, `?untyped`, `name: untyped`, `?name: untyped`, `*untyped`, `**untyped`. Use a concrete type only when the body proves it for every caller; a method such as `include?` that `String` and `Array` both answer proves nothing.
- A `&block` parameter goes after the parentheses, never inside them: `#: (untyped) ?{ (*untyped) -> untyped } -> void`.
- `void` where the caller ignores the result: controller actions, controller callbacks, mailer actions, `ActiveJob#perform`, `initialize` and rake-task helpers. Example: `AffiliationsController#index` gets `#: () -> void`.
- `bool` for a predicate only when every exit is `true`, `false`, a comparison or another predicate. Example: `ApplicationHelper#can_add` gets `#: (untyped, untyped) -> bool`.
- `String` when the last expression is a string literal, interpolation, `gsub` result or HTML helper output (`ActiveSupport::SafeBuffer` is a `String`). Example: `ApplicationHelper#tooltip_helper` gets `#: (untyped) -> String`.
- A class name, with `?` when it can miss (`find_by`, `detect`, `&.`), for a reader or finder that returns one object. Example: `CoreRules.find` gets `#: (untyped) -> Rulebook?`; its argument is only compared with `==`.
- `untyped` for everything else, including relations and scopes. Never name an `ActiveRecord_Relation` constant: without `rbs_rails` no RBS declares it.
- `attr_*` gets one trailing type for the whole line, `untyped` unless the type is proven.

Not checked: City of Brass has no Steep or `rbs_rails`, and adding them is out of scope. `Style/RbsInline/InvalidTypesAllowingColon` checks only that each signature parses.

### Complexity

No new runtime path and no new query. Two anonymous `Data`/`Struct` superclasses are built once at load, as before. RuboCop adds one rbs-inline parse per file at lint time. The gem upgrades add no code path of their own; image_processing 2 skips the sharpen step after resize, so a variant costs slightly less work.

### Advisory upgrades

Each gem moves to a release that fixes its advisories, within its current major where one exists. Versions come from the 2026-12-21 dry run.

| Gem | Locked | Target | Advisories | How it arrives | Major? |
|---|---|---|---|---|---|
| `rack` | 3.2.8 | 3.2.9 | 5 (1 High) | Rails, Capybara and others | no |
| `addressable` | 2.9.2 | 2.10.0 | 15 | Capybara, Ferrum (test group) | no |
| `action_text-trix` | 2.1.19 | 2.1.21 | 2 (1 High) | `actiontext (~> 2.1.15)` | no |
| `crass` | 1.0.8 | 1.0.10 | 2 | Loofah | no |
| `jwt` | 3.3.0 | 3.3.2 (`--patch`) | 1 | `gem "jwt"` | no |
| `omniauth` | 2.3.1 | 2.4.3 | 1 | `gem "omniauth"` | no |
| `image_processing` | 1.14.0 | 2.3.1 | 2 (both Critical) | `gem "image_processing", "~> 1.2"` | yes |

image_processing 2 in this app, from its CHANGELOG (2.0.0 to 2.3.1) and the Rails 8.1.4.1 source:

- `ruby-vips` becomes a soft dependency, so the `Gemfile` names it. All three environments use `variant_processor = :vips`. `mini_magick` leaves the lockfile; no code uses it.
- Unfuzzed libvips loaders are blocked by default in image_processing 2. That changes nothing here: the installed `activestorage-8.1.4.1/lib/active_storage/vips.rb` already calls `Vips.block_untrusted(true)` whenever ruby-vips loads, under image_processing 1.14 too.
- Sharpening after resize is off by default. The `:thumb` (200 × 200) and `:medium` (400 × 400) gallery variants and the rich-text previews (`blob.representation(resize_to_limit: ...)` in `_blob.html.erb`) pass no `sharpen:` option, so they come out slightly softer. The visual check compares them with a baseline taken on this branch before any gem moves.
- A missing soft dependency raises `LoadError` (2.0.2). The `Gemfile` line for `ruby-vips` prevents it; `AttachmentFilesController` does not rescue `LoadError`, and needs no change while the gem is present. A corrupted picture still raises `Vips::Error`, which the controller rescues and the corrupted-picture integration test covers.

### Invariants

- Every public method, `attr_*` and `Data`/`Struct` member outside `test/` and the exempt migration folders has a signature or attribute type. Enforced by the `Style/RbsInline/*` cops in `bundle exec rubocop` (pre-commit and CI).
- The lint config and todo file stay identical to `origin/main`. Enforced at review by `git diff --exit-code origin/main...HEAD -- .rubocop.yml .rubocop_todo.yml`.
- Outside the five value classes and every test folder, every changed line in a `.rb` file is an added `#:` or `#|` (wrapped signature) line, an added blank line, or an `attr_*` line that gained a trailing `#:` type and nothing else. Enforced at review by the diff check in `## Proof`.
- `Rulebook` predicates are true only for the string `"true"`, and `Rulebook` keeps `keyword_init: true`. Enforced by `test/lib/core_rules/rulebook_test.rb`.

### Alternatives

1. **Mostly `untyped`, concrete only where proven, one commit per area (chosen).** Mechanical, reviewable, no guessed type. Its cost: many signatures carry little type information, and a later Steep pass revisits them.
2. **Truthful concrete types everywhere** (relations as `Model::ActiveRecord_Relation`, columns typed from `db/schema.rb`). Rejected: about 930 methods would need individual reading, nothing verifies the result, and relation constants are unknown to RBS until `rbs_rails` exists, which is out of scope.
3. **Exempt folders with `# rbs_inline: disabled`, or regenerate `.rubocop_todo.yml` to absorb the new cops.** Rejected: both contradict the agreed decision to fix every offense in code and to never pass lint through a disable comment or a config edit.

For the two block classes, the cop message suggests a reopen (`Value = Data.define(...)` followed by `class Value ... end`). That form also passes the cops (linted 2026-12-20). The subclass form is chosen instead because the repository already uses it in three classes, so all five value classes read the same.

## Design decisions

- Typing convention: alternative 1, `untyped` unless the body, schema or JSON source proves the type. Etienne approved this default on 2026-12-20 (see `## Decisions`).
- Lock bump before the annotations: a `#:` line fails `Layout/LeadingCommentSpace` on the 0.1.0 pin, so annotations cannot land first. Lint is red on the commits between the bump and the last annotation commit; only the branch head must be green.
- Every commit leaves its staged files lint-clean. The shared lefthook pre-commit job (`~/Developer/dotfiles/lefthook.yml`) runs `rubocop -a --force-exclusion {staged_files}` with `stage_fixed: true`: it rejects a staged file that still has an offense, and it autocorrects and restages what it can. So a commit never stages a file with only part of its offenses fixed.
- No autocorrect for `MissingDataClassAnnotation`/`MissingStructClassAnnotation`: it writes guessed types. Hand-write the 24 attribute types before staging, so the pre-commit autocorrect finds nothing to write; after each commit, `git show --stat HEAD` and the diff are read to confirm the hook changed nothing unexpected. The alignment autocorrect (`DataClassCommentAlignment`, `StructClassCommentAlignment`) is safe and may run on those five files.
- One commit per advisory gem, with the smallest risk first: test-only and transitive gems (`crass`, `addressable`), then runtime gems within their major (`action_text-trix`, `rack`, `jwt`, `omniauth`), then the image_processing major last. A failure then points at one gem, and the major can be dropped without touching the others.
- The two regression tests (variant formats, virtual table token) land in their own commits before any gem moves, green on the current gems, so each later gem commit runs them against the new version.
- Evidence (`delivery-evidence`) is recorded once, in step 16, on the branch head. An entry recorded on an earlier commit goes stale with the next commit, and `deliver` refuses stale evidence.
- The gem upgrades come after the signature work, on the same branch, because the delivery checks run on the branch head and the audit must be green there (Etienne, 2026-12-21).

## Integration points

- `Gemfile.lock` GIT source for `rubocop-eirvandelden`.
- The lefthook pre-commit RuboCop job (shared config from the dotfiles remote) and the CI job `Lint Ruby (RuboCop)`.
- `CoreRules.all` builds `Rulebook` with keywords; `Entitybuilder::Entity::MonsterBuildable` builds `Value`. Neither caller changes.
- Active Storage variant processing (`Gallery::HasAttachedPicture` `:thumb` and `:medium`, `AttachmentFilesController`) through image_processing and ruby-vips.
- `Activeplay::VirtualTablesController#new_token` through `JWT.encode`.

## Files that change

- `Gemfile.lock` — new `rubocop-eirvandelden` revision and version; adds `rubocop-rbs_inline` and `rbs-inline`. Later, one commit per advisory gem with the versions in `### Advisory upgrades`; the image_processing commit also drops `mini_magick` and lists `ruby-vips` under DEPENDENCIES.
- `Gemfile` — `gem "image_processing", "~> 2.3"` and a new `gem "ruby-vips"` line, in the image_processing commit only.
- `test/fixtures/files/sample-large.jpg` and `sample-large.gif` — 600 × 450 pictures, written once with ruby-vips from `sample.png` (`Vips::Image.new_from_file("test/fixtures/files/sample.png").resize(10).crop(0, 0, 600, 450).write_to_file(...)`).
- `test/models/gallery/variant_formats_test.rb` — new: JPEG and GIF `:thumb` and `:medium` stay within their limits.
- `test/integration/activeplay_virtual_table_token_test.rb` — new: `new_token` returns a token that decodes with the secret.
- `test/lib/core_rules/rulebook_test.rb` — new unit test for the `Rulebook` predicates, `keyword_init` and `license`.
- `lib/core_rules/rulebook.rb` — `class Rulebook < Struct.new(...)` with attribute types and signed predicates.
- `engines/entitybuilder/app/models/entitybuilder/entity/monster_buildable/value.rb` — `class Value < Data.define(...)` with attribute types and a signed predicate.
- `engines/entitybuilder/app/models/entitybuilder/encounter_difficulty.rb`, `monster_stats.rb`, `monster_target.rb` — member lists split over lines with aligned attribute types, plus method signatures.
- All offenses per area (signatures, attribute types and block forms together; 953 in 206 files, of which 927 are missing signatures), measured on 2026-12-20 (offenses / files): `lib/` 76 / 13; `app/` 165 / 35; `config/initializers/paperclip.rb` 2 / 1; `engines/activeplay` 12 / 3; `engines/billing` 24 / 6; `engines/campaignmanager` 67 / 17; `engines/entitybuilder` 323 / 56; `engines/gallery` 22 / 6; `engines/importer` 45 / 16; `engines/report` 21 / 13; `engines/rulebuilder` 54 / 11; `engines/storybuilder` 64 / 13; `engines/support` 18 / 4; `engines/worldbuilder` 60 / 12. The exact list comes from `bundle exec rubocop --only Style/RbsInline --format emacs` after the lock bump.

## Order of work

1. Write `test/lib/core_rules/rulebook_test.rb`. Run it; it passes against the current block form. Commit.
2. Turn `Rulebook` and `Value` into `class X < Struct.new(...)`/`class X < Data.define(...)` with the methods in the class body (no annotations yet). Run the Rulebook test, `test/models/entitybuilder/entity/monster_buildable_test.rb` and `test/models/entitybuilder/entity/versionable_test.rb`; `bundle exec rubocop` on the two files stays green on the 0.1.0 pin. Commit.
3. Stop here unless `## Decisions` holds Etienne's dated approval of `rubocop-rbs_inline` and `rbs-inline`; without it, report a `Decision needed:` line and do not run the update. Then run `bundle update rubocop-eirvandelden --conservative`, then `bi`. Run the revision check from `## Proof`, and put the locked SHA in the commit message. Check that the `Gemfile.lock` diff holds only the revision, version, `rubocop (~> 1.92)`, `rubocop-rbs_inline` and `rbs-inline` changes. Run `bundle exec rubocop --only Style/RbsInline --format offenses` and record the count. Commit.
4. Add the 24 attribute types and every method signature to the five value classes, so each staged file is lint-clean. Commit.
5. Add signatures to `lib/`, `config/initializers/paperclip.rb` and `app/`, following the typing convention. `bundle exec rubocop lib app config` reports no offenses. Commit.
6. Add signatures per engine, one commit per engine, in alphabetical order. After each, `bundle exec rubocop engines/<engine>` reports no offenses.
7. Run `bundle exec rubocop --parallel` (no offenses), `bin/rails test` and `bin/rails test:system` (green), and the diff checks in `## Proof`.
8. Stop here unless Etienne accepted this revision. Write the two fixtures and `test/models/gallery/variant_formats_test.rb`; run it green on image_processing 1.14. Commit. Write `test/integration/activeplay_virtual_table_token_test.rb` (sign in a user with a resident, set `ACTIVEPLAY_SECRET` to a 32-byte value for the test and restore it after, request `new_token`, decode the rendered token with the secret and `algorithm: "HS256"`, assert the payload keys `name`, `color`, `residentId`, `characterId`, `campaignId` and `exp`); run it green on jwt 3.3.0. Commit.
9. Baseline, before any gem moves: on this branch, with `bin/dev` on a scratch copy of the development database (never the original), upload `sample-large.jpg`, `sample.png` and `sample-large.gif` to the gallery and one `sample-large.jpg` into a rich-text message. Download each `/attachments/gallery/.../thumb` and `/medium` URL and the message preview image into the scratchpad, and note their dimensions.
10. `bundle update crass --conservative`, then `bi`. Check that the `Gemfile.lock` diff names only `crass`. Run `bin/rails test`. Commit.
11. The same for `addressable`. Commit.
12. The same for `action_text-trix`; also run `bin/rails test:system`. Commit.
13. The same for `rack`. Commit.
14. `bundle update jwt --patch --conservative`, then `bi`; the lock must name only `jwt (3.3.2)`. Run `bin/rails test`, which includes the token test. Commit.
15. The same as step 10 for `omniauth`. Commit.
16. Stop here unless `## Decisions` holds Etienne's dated approval of the image_processing major, the `ruby-vips` line and the removal of `mini_magick`. Change the `Gemfile` to `gem "image_processing", "~> 2.3"` followed by `gem "ruby-vips"`. Run `bundle update image_processing ruby-vips mini_magick --conservative`, then `bi`. Check that the `Gemfile.lock` diff holds only `image_processing`, the removed `mini_magick` and the new `ruby-vips` DEPENDENCIES entry. Run `bin/rails test` and `bin/rails test:system`. Repeat the step 9 uploads and downloads, and compare each picture with its baseline: the same dimensions, and no visible damage beyond softer edges. Commit.
17. On the branch head, run and record every check in `## Proof` with `delivery-evidence`, including `bundle exec bundler-audit check --update` (`No vulnerabilities found`) and everything in step 7.

## Risks

- A wrong concrete type misleads a later Steep adoption. Mitigated by the typing convention: concrete only when proven on sight.
- A new `#:` line pushes a line over 120 characters, or sits between one-line `def`s without a blank line. Fix by layout (wrap the signature, add the blank line), never by config.
- The upstream `main` revision may move between planning (`66bb976`) and implementation. The implementer locks whatever `main` holds then, re-runs the measurement, and reports a changed offense count or a new cop in the PR body. A new major (2.x) on `main` stops the work and becomes a question for Etienne.
- `--conservative` could fail on a constraint clash. The dry run on 2026-12-20 resolved cleanly; if it fails later, stop and ask before touching any other gem.
- The subclass form adds one anonymous `Data`/`Struct` class to the ancestors of `Value` and `Rulebook`. No code reads their superclass (the form already serves three classes). Each class body sits in the same file as its constant, so any load path defines both together: Zeitwerk for `value.rb`, `require "core_rules/rulebook"` in `lib/core_rules.rb` for `rulebook.rb`.
- The commits between step 3 and the last annotation commit fail CI lint if pushed alone. Push only after step 7, or accept a red intermediate CI run on the draft branch.
- A gem update pulls in a further gem or a newer dependency. `--conservative` keeps shared dependencies where they are; the per-commit lockfile check catches anything else. An unexpected gem stops the step and becomes a question for Etienne.
- Thumbnails and rich-text previews look softer without the sharpen step. The step 16 comparison shows it. A clearly worse picture becomes a question for Etienne; adding `sharpen:` to the variants is a behaviour choice outside this plan.
- `ruby-vips` missing from the `Gemfile` would raise `LoadError` on the first variant, which `AttachmentFilesController` does not rescue. The `gem "ruby-vips"` line and the variant format test both guard it.
- jwt 3.3.x encodes with any secret length; jwt 3.4.0 starts warning about HMAC secrets shorter than RFC 7518 requires. Holding jwt to 3.3.2 avoids that warning on every Active Play page load. A later jwt upgrade needs a check of the production `ACTIVEPLAY_SECRET` length first.
- `rack` 3.2.9 changes multipart parsing (one advisory is about the boundary). The gallery upload integration and system tests send multipart requests and catch a break.
- Advisory data changes daily. A new advisory published before delivery fails the audit again; it then goes to Etienne as a question, not into this branch on its own.

## Proof

All diff checks compare committed work with the merge base: run `git fetch origin` first.

- Lock resolves 1.0.0 from GitHub at the upstream `main` revision fetched in step 3, `Gemfile` changed only for image_processing → check: right after step 3, `test "$(git ls-remote https://github.com/eirvandelden/rubocop-eirvandelden.git refs/heads/main | cut -f1)" = "$(awk '/rubocop-eirvandelden.git/{getline; print $2}' Gemfile.lock)"` exits 0, and the step 3 commit message records that SHA. Before delivery, `awk '/rubocop-eirvandelden.git/{getline; print $2}' Gemfile.lock` still prints the recorded SHA; `ls-remote` then only reports in the PR body whether upstream `main` moved since, and is no gate. `grep 'rubocop-eirvandelden (1.0.0)' Gemfile.lock` matches. `git diff -U0 origin/main...HEAD -- Gemfile | grep -E '^[-+][^-+]'` prints exactly `-gem "image_processing", "~> 1.2"`, `+gem "image_processing", "~> 2.3"` and `+gem "ruby-vips"`.
- The advisories are fixed → check: in step 17, `~/.claude/skills/finish/scripts/delivery-evidence run --kind audit --name bundler-audit -- bundle exec bundler-audit check --update` exits 0 and prints `No vulnerabilities found`.
- One commit per advisory gem, each naming only its gem → check: for each of the seven commits, `git show <commit> -- Gemfile.lock | grep -E '^[-+] {4}[a-z]'` lists only that gem's old and new line (the image_processing commit adds the removed `mini_magick` lines; its DEPENDENCIES section also changes the `image_processing` constraint and adds `ruby-vips`).
- JPEG and GIF gallery variants stay within their limits → `test/models/gallery/variant_formats_test.rb` `test_a_jpeg_processes_thumb_and_medium_within_their_limits` and `test_a_gif_processes_thumb_and_medium_within_their_limits` (each asserts the processed variant's width and height with `Vips::Image.new_from_buffer`). PNG variants and the corrupted-picture path stay covered by `test/models/gallery/map_image_test.rb`, `resident_image_test.rb` and `test/integration/gallery_*_upload_test.rb`.
- Gallery thumbnails and rich-text previews still render in the browser → check: the step 16 uploads and downloads match the step 9 baseline in dimensions, and the pages show each picture. Recorded in step 17 with `~/.claude/skills/finish/scripts/delivery-evidence record --kind browser --name image-variants --status pass --scenario "<the uploads and pages visited>" --result "<dimensions seen, baseline vs branch>" --paths Gemfile Gemfile.lock --limits "sharpening after resize is off; edges are slightly softer"`. This check is manual; the variant format test is its automated part.
- A virtual table token still decodes with the real payload → `test/integration/activeplay_virtual_table_token_test.rb` `test_new_token_returns_a_token_that_decodes_with_the_secret`, run on jwt 3.3.0 in step 8 and on 3.3.2 in step 14.
- A `#:` signature above a public `def` passes → check: `printf '# Says hello.\nclass Greeter\n  #: (String) -> String\n  def greet(name)\n    "Hello #{name}"\n  end\nend\n' | bundle exec rubocop --stdin lib/greeter.rb` exits 0. The same sample fails `Layout/LeadingCommentSpace` on `main` today (measured 2026-12-20).
- Whole repository lints clean → check: `bundle exec rubocop --parallel` prints `no offenses detected`, and the CI job `Lint Ruby (RuboCop)` is green on the PR.
- No disable comment and no config edit → check: `git diff --exit-code origin/main...HEAD -- .rubocop.yml .rubocop_todo.yml` exits 0, and `git diff origin/main...HEAD -- '*.rb' | grep -E '^\+.*(rubocop:disable|rbs_inline: disabled)'` prints nothing.
- Invariant: outside the five value classes and test folders, only `#:`/`#|` lines, blank lines and `attr_*` lines change → check: `git diff -U0 origin/main...HEAD -- '*.rb' ':!lib/core_rules/rulebook.rb' ':!engines/entitybuilder/app/models/entitybuilder/entity/monster_buildable/value.rb' ':!engines/entitybuilder/app/models/entitybuilder/encounter_difficulty.rb' ':!engines/entitybuilder/app/models/entitybuilder/monster_stats.rb' ':!engines/entitybuilder/app/models/entitybuilder/monster_target.rb' ':(exclude,glob)**/test/**' | grep -E '^[-+]([^-+]|$)' | grep -v -E '^\+[[:space:]]*#[:|]|^\+[[:space:]]*$|^\+[[:space:]]*attr_[[:alnum:]_]+ .*#: [^[:space:]]|^-[[:space:]]*attr_'` prints nothing. Each removed `attr_*` line equals an added one once the trailing comment is cut (two `attr_accessor` lines were measured): `diff <(git diff -U0 origin/main...HEAD -- '*.rb' | grep -E '^-[[:space:]]*attr_' | sed -E 's/^-[[:space:]]*//' | sort) <(git diff -U0 origin/main...HEAD -- '*.rb' | grep -E '^\+[[:space:]]*attr_' | sed -E 's/^\+[[:space:]]*//; s/[[:space:]]*#:.*//' | sort)` exits 0. Both commands use POSIX classes because macOS `sed` and `grep` lack `\s`; both were run on 2026-12-20 against a sample diff, where the filter printed only an added `def` and the pair check failed on a dropped accessor.
- A rulebook marked `"true"` is active; `"false"` or missing is not (same for stock and d20 system) → `test/lib/core_rules/rulebook_test.rb` `test_active_only_when_the_json_says_true`, `test_stock_only_when_the_json_says_true`, `test_d20_system_only_when_the_json_says_true`.
- Invariant: `Rulebook` is built from keywords, enforced by `keyword_init: true` → `test/lib/core_rules/rulebook_test.rb` `test_is_built_from_keywords` (asserts `CoreRules::Rulebook.keyword_init?` and that a positional `CoreRules::Rulebook.new("dnd5e")` raises `ArgumentError`).
- A rulebook keeps its `license` object → `test/lib/core_rules/rulebook_test.rb` `test_keeps_the_license_object`.
- An edited monster builder value needs manual revision; an untouched one does not → existing `test/models/entitybuilder/entity/monster_buildable_test.rb` (the `needs_manual_revision?` assertions) and `test/models/entitybuilder/entity/versionable_test.rb`.
- Behaviour unchanged → check: `bin/rails test` and `bin/rails test:system` pass locally, and the whole CI `Test` job (both steps) is green on the PR.
- Query count: Not affected: no new query. The gem upgrades change no query.

Per changed file, the unit tests expected:
- `lib/core_rules/rulebook.rb`: `Rulebook#active?` true only for `"true"`, `Rulebook#stock?` true only for `"true"`, `Rulebook#d20_system?` true only for `"true"`, `Rulebook` is built from keywords, `Rulebook#license` keeps the JSON object.
- `engines/entitybuilder/app/models/entitybuilder/entity/monster_buildable/value.rb`: `Value#needs_manual_revision?` follows `edited` (existing tests).
- Every other file: signatures only, proven by lint; no new test.
- `Gemfile` and `Gemfile.lock`: dependency configuration. The variant format test and the token test guard the two gems with runtime code paths here (image_processing, jwt); the existing suite, the system tests, the audit and the browser check prove the rest.

Test setup: `Rulebook` tests build the struct directly with string values, no fixtures. Existing fixtures cover the monster builder tests.

---
Domain skills applied: dependencies, ruby-style, software-design, rails-testing, glossary.

## Critique

### Round 1 (Claude opus, fresh session)

- `license` was typed `String?`, but 9 of 11 rulebook JSON files store an object there → fixed (typed `Hash[String, String]?` after checking every file; added an acceptance criterion and `test_keeps_the_license_object`)
- `test_builds_from_keywords` could not prove `keyword_init: true`, because Ruby 4 structs accept keywords without it → fixed (the test asserts `Rulebook.keyword_init?` and that a positional argument raises `ArgumentError`)
- Step 4 would fail the pre-commit hook, which runs `rubocop -a` on staged files and leaves method signatures missing in the five value classes → fixed (step 4 adds every signature in those files; Design decisions describe the hook's autocorrect and the post-commit diff check)
- The "only `#:` lines" check failed on wrapped `#|` signature lines and silently passed blank lines → fixed (both filters changed so wrapped signature lines and blank lines pass, as the invariant now says; the exact filters are in Proof and were run on a sample diff)
- The disable-comment grep would match `plan.md` itself → fixed (the grep runs on `'*.rb'` only)
- `git diff main` compares against a possibly stale local `main` → fixed (every check uses `git diff origin/main...HEAD` after `git fetch origin`)
- The plan claimed a `Value` shape was linted that was not → fixed (both classes now use the subclass form the repository already uses; exactly the two snippets in Signatures were linted, and the reopen form was linted too)
- The Proof sample used an endless method that was never measured → fixed (the Proof uses the measured multi-line sample, which fails on `main` and passes on 1.0.0)
- Two typing examples broke the "concrete only when proven" rule → fixed (both examples now take `untyped` parameters, see Design; the parameter rule names `include?` as proving nothing)
- The block syntax sat inside the parameter list → fixed (a separate rule in Design shows a full signature with a block after the parameter list, and that example lints)
- The per-area counts were labelled "signatures only" but counted all offenses → fixed (relabelled as all offenses, with the 927 signature count named)
- The Zeitwerk claim was wrong for `rulebook.rb`, which `lib/core_rules.rb` requires → fixed (the risk names both load paths)

### Round 2 (Claude opus, fresh session)

- The pathspec `':!**/test/**'` did not exclude the root `test/` folder, so the new Rulebook test would fail the invariant check → fixed (the Proof pathspec now uses glob magic, verified to exclude all 268 root test files; the invariant says "every test folder")
- Step 3 ran the lock update with no gate for the open dependency question → fixed (step 3 stops unless `## Decisions` holds Etienne's dated approval; the open question says the accepting session records it there)
- The lockfile check had no expected value → fixed (compares the locked revision with `git ls-remote` of upstream `main`, after step 3 and before delivery)
- The invariant filter let any `attr_*` change through → fixed (added lines must match `attr_\w+ .*#: \S`, and a second command shows each removed `attr_*` line next to its added line with the comment cut; tested on a sample diff that drops an accessor)
- "Behaviour unchanged" skipped the system tests → fixed (step 7 and the Proof line run `bin/rails test:system` too, and the whole CI `Test` job must be green)

### Round 3 (Claude opus, fresh session)

- The invariant filter written in `## Proof` lost its leading `+` signs, so it flagged every correct line; the "tested" claim did not hold for the written text → fixed (the round 2 rewrite had passed the text through Ruby `String#sub!`, which read `\+` and `\1` as back-references; the line was rewritten verbatim with POSIX classes and run on a sample diff, where it printed only an added `def`)
- The `attr_*` pair command dropped the sign and used `\s`, which macOS `sed` does not support → fixed (replaced by a `diff` of the sorted removed and added `attr_*` lines with POSIX classes; it exits 1 on a dropped accessor and 0 on a pure comment addition)
- Comparing the lock with the live upstream `main` before delivery contradicted the criterion that accepts the revision fetched in step 3 → fixed (step 3 records the locked SHA in its commit message; before delivery the lock must still hold that SHA, and `ls-remote` only reports upstream movement in the PR body)

### Round 4 (Claude opus, fresh session, revision 2)

- Action Text image previews in `_blob.html.erb` also go through image_processing and lose sharpening, but only the gallery was covered → fixed (affected systems, outcome, design, acceptance criteria, risks and the step 9 and 16 comparison now include one rich-text JPEG preview)
- The jwt evidence recorded on the jwt commit would go stale after later commits, and the evidence commands lacked required arguments → fixed (all evidence is recorded in step 17 on the branch head; Proof gives the full `run` and `record` command forms)
- The jwt proof used a toy payload and never called `new_token` → fixed (a new integration test requests `new_token` with a 32-byte secret and decodes the real token; it runs before and after the jwt bump; the `show` action is named too)
- The jwt target 3.5.0 broke the plan's own release-line rule and pulled in 3.4 and 3.5 behaviour changes → fixed (jwt moves with `--patch` to 3.3.2, verified by a dry run; a risk names the 3.4 secret-length warning)
- Blocking unfuzzed loaders is not a change here, because Rails 8.1.4.1 already calls `Vips.block_untrusted`, and the `LoadError` and `Vips::Error` paths were mixed → fixed (design, risks and the open question now list only the soft dependency and sharpening; the `LoadError` risk is separate and guarded by the `ruby-vips` line)
- The advisory count said 29 but the breakdown sums to 28 → fixed (the problem says 28)
- The Critical advisories were said to be fixed from 2.0.1 → fixed (GHSA-v99p-m5vm-fqqc from 2.0.1, GHSA-jm85-wxjw-3vv5 from 2.0.3)
- A baseline on `origin/main` needed a second checkout and bundle, and the plan did not say how variants are saved → fixed (step 9 takes the baseline on this branch before any gem moves and downloads each variant URL into the scratchpad)
- JPEG and GIF variants rested on a manual check only → fixed (a new model test processes `:thumb` and `:medium` for 600 × 450 JPEG and GIF fixtures and asserts the limits; the browser check is named as manual)
- The approval line said seven upgrades were approved while the major was still pending → fixed (the constraint now says the image_processing major is still pending)
- The untracked `bin/ci` was not addressed → fixed (out of scope names it; every step stages by path)
