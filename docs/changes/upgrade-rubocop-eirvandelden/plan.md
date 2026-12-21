# Plan: Upgrade rubocop-eirvandelden to 1.0.0

Author: Claude (for Etienne van Delden). Status: accepted (2026-12-21). Type: chore. Delivery: autonomous. Codex: no.

## Problem

City of Brass pins `rubocop-eirvandelden` at revision `b9885e72` (gem version 0.1.0). Under that config a `#:` RBS inline signature fails `Layout/LeadingCommentSpace` ("Missing space after `#`"). The coming release-on-merge change copies scripts from appkit byte for byte, and those scripts carry `#:` signatures on their public methods. Today those copies cannot pass this repository's RuboCop.

## Proposed outcome

The repository lints with `rubocop-eirvandelden` 1.0.0 (upstream `main`, revision `66bb976` at the time of writing). A `#:` signature above a `def` passes RuboCop. Every public method, `attr_*`, and `Data`/`Struct` attribute outside `test/` carries the signature or type that 1.0.0 demands, so `bundle exec rubocop` reports no offenses. Application behaviour does not change.

## Affected users and systems

- Developers and agents that lint this repository: the lefthook pre-commit RuboCop job and the CI job `Lint Ruby (RuboCop)` in `.github/workflows/ci.yml`.
- The release-on-merge change that follows this one: it depends on this upgrade being merged first.
- No end user of cityofbrass.io: no runtime code path changes.

## Constraints

- Ruby 4.0.10 (`.ruby-version`) meets the gem's `required_ruby_version >= 4.0`. RuboCop 1.92.2 (locked) meets its `rubocop ~> 1.92`.
- Personal gems stay referenced from GitHub with no version restriction (`dependencies` skill). The `Gemfile` line does not change; only `Gemfile.lock` moves to the new revision.
- Never add a `rubocop:disable` comment, a `# rbs_inline: disabled` comment, or an edit to `.rubocop.yml` or `.rubocop_todo.yml` to pass lint.
- Never regenerate `.rubocop_todo.yml`.
- Install gems with `bi`, never `bundle install`.
- Use `bundle update rubocop-eirvandelden --conservative`, never a plain `bundle update`.
- Approved permissions (brainstorm, 2026-12-20): the upgrade of `rubocop-eirvandelden` itself. Besides that, only the following is approved under playbook rules 8, 9, 11, 12 or 13: the two transitive development gems the upgrade adds, `rubocop-rbs_inline 2.0.0` (the plugin that runs the `Style/RbsInline/*` cops) and `rbs-inline 0.14.0` (its `#:` parser), approved by Etienne on 2026-12-20 (see `## Decisions`). The `Gemfile` gains no line.
- `Layout/LineLength` stays at 120 characters; a long signature wraps or is shortened, never excluded.

## In scope

- Move `Gemfile.lock` to the current `rubocop-eirvandelden` revision (1.0.0 plus the Unreleased entries on `main`). A dry run (`bundle lock --update rubocop-eirvandelden --conservative` into a scratch lockfile) showed the only lockfile changes: the revision and version, `rubocop (~> 1.92)`, and the new gems `rubocop-rbs_inline 2.0.0` and `rbs-inline 0.14.0`.
- Add a `#:` method type signature above every public method and a `#:` type after every `attr_*` that 1.0.0 flags: 927 `Style/RbsInline/MissingTypeAnnotation` offenses in 206 files (measured on 2026-12-20).
- Add `#:` attribute types to the `Data.define`/`Struct.new` members: 17 `MissingDataClassAnnotation` and 7 `MissingStructClassAnnotation` offenses in `encounter_difficulty.rb`, `monster_buildable/value.rb`, `monster_stats.rb`, `monster_target.rb` and `lib/core_rules/rulebook.rb`.
- Move the methods out of the two block forms (`DataDefineWithBlock` in `Entitybuilder::Entity::MonsterBuildable::Value`, `StructNewWithBlock` in `CoreRules::Rulebook`) into a class body that subclasses the `Data.define`/`Struct.new` call, the form `MonsterTarget`, `MonsterStats` and `EncounterDifficulty` already use.
- A unit test for `CoreRules::Rulebook`, which has none today, before its block moves.

## Out of scope

- Adding Steep, `rbs_rails` or an `rbs_collection.yaml`. The signatures are parsed by RuboCop and checked by nobody else.
- Fixing the 1431 lines of existing exclusions in `.rubocop_todo.yml`.
- Upgrading any other gem, including `rubocop` and its other plugins.
- The release-on-merge change and the appkit scripts it copies.
- Enabling YARD cops (1.0.0 turns them off by default; the repository never documented with YARD).
- Any behaviour change, including the unescaped interpolation in `ApplicationHelper#tooltip_helper`. Orthogonal findings go to a separate branch.

## Acceptance criteria

- `Gemfile.lock` resolves `rubocop-eirvandelden (1.0.0)` from `https://github.com/eirvandelden/rubocop-eirvandelden.git` at the upstream `main` revision the implementer fetched; the `Gemfile` is unchanged.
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

No new runtime path and no new query. Two anonymous `Data`/`Struct` superclasses are built once at load, as before. RuboCop adds one rbs-inline parse per file at lint time.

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

## Integration points

- `Gemfile.lock` GIT source for `rubocop-eirvandelden`.
- The lefthook pre-commit RuboCop job (shared config from the dotfiles remote) and the CI job `Lint Ruby (RuboCop)`.
- `CoreRules.all` builds `Rulebook` with keywords; `Entitybuilder::Entity::MonsterBuildable` builds `Value`. Neither caller changes.

## Files that change

- `Gemfile.lock` — new `rubocop-eirvandelden` revision and version; adds `rubocop-rbs_inline` and `rbs-inline`.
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

## Risks

- A wrong concrete type misleads a later Steep adoption. Mitigated by the typing convention: concrete only when proven on sight.
- A new `#:` line pushes a line over 120 characters, or sits between one-line `def`s without a blank line. Fix by layout (wrap the signature, add the blank line), never by config.
- The upstream `main` revision may move between planning (`66bb976`) and implementation. The implementer locks whatever `main` holds then, re-runs the measurement, and reports a changed offense count or a new cop in the PR body. A new major (2.x) on `main` stops the work and becomes a question for Etienne.
- `--conservative` could fail on a constraint clash. The dry run on 2026-12-20 resolved cleanly; if it fails later, stop and ask before touching any other gem.
- The subclass form adds one anonymous `Data`/`Struct` class to the ancestors of `Value` and `Rulebook`. No code reads their superclass (the form already serves three classes). Each class body sits in the same file as its constant, so any load path defines both together: Zeitwerk for `value.rb`, `require "core_rules/rulebook"` in `lib/core_rules.rb` for `rulebook.rb`.
- The commits between step 3 and the last annotation commit fail CI lint if pushed alone. Push only after step 7, or accept a red intermediate CI run on the draft branch.

## Proof

All diff checks compare committed work with the merge base: run `git fetch origin` first.

- Lock resolves 1.0.0 from GitHub at the upstream `main` revision fetched in step 3, `Gemfile` unchanged → check: right after step 3, `test "$(git ls-remote https://github.com/eirvandelden/rubocop-eirvandelden.git refs/heads/main | cut -f1)" = "$(awk '/rubocop-eirvandelden.git/{getline; print $2}' Gemfile.lock)"` exits 0, and the step 3 commit message records that SHA. Before delivery, `awk '/rubocop-eirvandelden.git/{getline; print $2}' Gemfile.lock` still prints the recorded SHA; `ls-remote` then only reports in the PR body whether upstream `main` moved since, and is no gate. `grep 'rubocop-eirvandelden (1.0.0)' Gemfile.lock` matches, and `git diff --exit-code origin/main...HEAD -- Gemfile` exits 0.
- A `#:` signature above a public `def` passes → check: `printf '# Says hello.\nclass Greeter\n  #: (String) -> String\n  def greet(name)\n    "Hello #{name}"\n  end\nend\n' | bundle exec rubocop --stdin lib/greeter.rb` exits 0. The same sample fails `Layout/LeadingCommentSpace` on `main` today (measured 2026-12-20).
- Whole repository lints clean → check: `bundle exec rubocop --parallel` prints `no offenses detected`, and the CI job `Lint Ruby (RuboCop)` is green on the PR.
- No disable comment and no config edit → check: `git diff --exit-code origin/main...HEAD -- .rubocop.yml .rubocop_todo.yml` exits 0, and `git diff origin/main...HEAD -- '*.rb' | grep -E '^\+.*(rubocop:disable|rbs_inline: disabled)'` prints nothing.
- Invariant: outside the five value classes and test folders, only `#:`/`#|` lines, blank lines and `attr_*` lines change → check: `git diff -U0 origin/main...HEAD -- '*.rb' ':!lib/core_rules/rulebook.rb' ':!engines/entitybuilder/app/models/entitybuilder/entity/monster_buildable/value.rb' ':!engines/entitybuilder/app/models/entitybuilder/encounter_difficulty.rb' ':!engines/entitybuilder/app/models/entitybuilder/monster_stats.rb' ':!engines/entitybuilder/app/models/entitybuilder/monster_target.rb' ':(exclude,glob)**/test/**' | grep -E '^[-+]([^-+]|$)' | grep -v -E '^\+[[:space:]]*#[:|]|^\+[[:space:]]*$|^\+[[:space:]]*attr_[[:alnum:]_]+ .*#: [^[:space:]]|^-[[:space:]]*attr_'` prints nothing. Each removed `attr_*` line equals an added one once the trailing comment is cut (two `attr_accessor` lines were measured): `diff <(git diff -U0 origin/main...HEAD -- '*.rb' | grep -E '^-[[:space:]]*attr_' | sed -E 's/^-[[:space:]]*//' | sort) <(git diff -U0 origin/main...HEAD -- '*.rb' | grep -E '^\+[[:space:]]*attr_' | sed -E 's/^\+[[:space:]]*//; s/[[:space:]]*#:.*//' | sort)` exits 0. Both commands use POSIX classes because macOS `sed` and `grep` lack `\s`; both were run on 2026-12-20 against a sample diff, where the filter printed only an added `def` and the pair check failed on a dropped accessor.
- A rulebook marked `"true"` is active; `"false"` or missing is not (same for stock and d20 system) → `test/lib/core_rules/rulebook_test.rb` `test_active_only_when_the_json_says_true`, `test_stock_only_when_the_json_says_true`, `test_d20_system_only_when_the_json_says_true`.
- Invariant: `Rulebook` is built from keywords, enforced by `keyword_init: true` → `test/lib/core_rules/rulebook_test.rb` `test_is_built_from_keywords` (asserts `CoreRules::Rulebook.keyword_init?` and that a positional `CoreRules::Rulebook.new("dnd5e")` raises `ArgumentError`).
- A rulebook keeps its `license` object → `test/lib/core_rules/rulebook_test.rb` `test_keeps_the_license_object`.
- An edited monster builder value needs manual revision; an untouched one does not → existing `test/models/entitybuilder/entity/monster_buildable_test.rb` (the `needs_manual_revision?` assertions) and `test/models/entitybuilder/entity/versionable_test.rb`.
- Behaviour unchanged → check: `bin/rails test` and `bin/rails test:system` pass locally, and the whole CI `Test` job (both steps) is green on the PR.
- Query count: Not affected: no runtime code path changes.

Per changed file, the unit tests expected:
- `lib/core_rules/rulebook.rb`: `Rulebook#active?` true only for `"true"`, `Rulebook#stock?` true only for `"true"`, `Rulebook#d20_system?` true only for `"true"`, `Rulebook` is built from keywords, `Rulebook#license` keeps the JSON object.
- `engines/entitybuilder/app/models/entitybuilder/entity/monster_buildable/value.rb`: `Value#needs_manual_revision?` follows `edited` (existing tests).
- Every other file: signatures only, proven by lint; no new test.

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
