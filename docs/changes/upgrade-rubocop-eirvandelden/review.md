# Review: upgrade-rubocop-eirvandelden

## Round 1 — 2026-12-21T12:07:13Z — c99c68f

Checks run: `bundle exec rubocop --parallel` → 1110 files, no offenses. `bin/rails test` → 1478 runs, 0 failures, 0 errors, 0 skips. `bin/rails test:system` not run in this round. No REVIEW.md at the repository root: the default passes applied.

Compliance (plan.md acceptance criteria):

- Lock resolves `rubocop-eirvandelden (1.0.0)` at `66bb976d`, equal to upstream `main` now; `Gemfile` unchanged; the step 3 commit message records the SHA → met (diff checks).
- `#: (String) -> String` above a public `def` passes → met (`rubocop --stdin` sample exits 0).
- Whole repository lints clean → met (`rubocop --parallel`).
- No disable comment, no config edit → met (`git diff --exit-code` on `.rubocop.yml`/`.rubocop_todo.yml`; grep prints nothing). The `#:`/`#|`/`attr_*` invariant filter prints nothing and the `attr_*` pair check exits 0; the three `.rake` files (outside the `'*.rb'` pathspec) add only `#:` lines.
- Rulebook predicates true only for `"true"` → `test/lib/core_rules/rulebook_test.rb` (three predicate tests).
- Rulebook built from keywords, keeps `license` → `test_is_built_from_keywords`, `test_keeps_the_license_object`.
- Edited monster builder value needs manual revision → existing `monster_buildable_test.rb`, `versionable_test.rb` (green).
- `bin/rails test` passes → met. No existing test was weakened, skipped or deleted.

Findings:

- [ ] Important: Methods whose result callers use are signed `-> void`, a wrong type the plan's convention rules out ("`void` where the caller ignores the result"; "a wrong type is worse than `untyped`"). `current_user` and `current_admin` return the account, `user_signed_in?`/`admin_signed_in?` are `helper_method` predicates read in views, `start_new_session_for` returns the session record, and `stock_content_available?` is a `helper_method` that views and `LinkedRulesController` branch on — `app/controllers/concerns/authentication.rb:13` (also :19, :25, :30, :46) and `app/controllers/application_controller.rb:37` → fixed (Sign proven return types on predicates and helper methods)
- [ ] Important: The signatures do not follow the accepted `### Signatures` and typing convention. The design signs the `Rulebook` and `Value` predicates `#: () -> bool`, but the diff signs them `#: () -> untyped`. Across all 925 added signatures, no return type is `bool`, `String` or a class name, so the plan's named examples are not met either: `ApplicationHelper#can_add` (`-> bool`), `ApplicationHelper#tooltip_helper` (`-> String`), `CoreRules.find` (`-> Rulebook?`) — `lib/core_rules/rulebook.rb:12`, `engines/entitybuilder/app/models/entitybuilder/entity/monster_buildable/value.rb:11`, `app/helpers/application_helper.rb:3`, `app/helpers/application_helper.rb:14`, `lib/core_rules.rb:25` → fixed (Sign proven return types on predicates and helper methods)
- [ ] Nit: One-line `def`s with a signature sit back to back without a blank line, so each `#:` reads as trailing the previous method; the `### Signatures` snippet separates them — `lib/core_rules/rulebook.rb:12` (also `engines/entitybuilder/app/models/entitybuilder/monster_stats.rb:52`) → fixed (Separate one-line defense methods in MonsterStats)
- [ ] Nit: Untracked `bin/ci` is outside the plan's scope and requires `config/ci.rb`, which does not exist; keep it out of this branch — `bin/ci:1` → dismissed: bin/ci is untracked, predates this work and is never staged; no commit on the branch holds it

## Round 2 — 2026-12-21T13:24:37Z — 852c2e0

Checks run: `bundle exec rubocop --parallel` → 1110 files, no offenses. `bin/rails test` → 1478 runs, 0 failures, 0 errors, 0 skips. `bin/rails test:system` → 9 runs, 0 failures, 0 errors, 0 skips. No REVIEW.md at the repository root: the default passes applied (Bugs, Security, Compliance, Design).

Round 1 follow-up:

- `-> void` on used results: `current_user`/`current_admin`/`start_new_session_for` are now `-> untyped`; `user_signed_in?`, `admin_signed_in?` and `stock_content_available?` are `-> bool`. No method outside controller actions, callbacks, mailers, jobs, rake helpers and `initialize` is left `-> void` except `authenticate_user!`, `authenticate_admin!` (callbacks) and `terminate_session` (result ignored) → confirmed fixed.
- Typing convention: 0ae35c1 signs 44 methods with `bool`, `String`, `String?`, `Rulebook?` or `Array[Rulebook]`. Each body was read: every `bool` method exits only through `true`, `false`, a comparison or another predicate; `tooltip_helper` returns `html_safe` output and `name_scrubber` a `gsub` result; `CoreRules.all` maps to `Rulebook.new`. Predicates that can return an `untyped` argument (`can_show?` returning `is_admin`, `Resident#active?` returning `user.status`) correctly stay `untyped` → confirmed fixed.
- One-line `def`s in `Rulebook` and `MonsterStats` are now one blank line apart → confirmed fixed.

Compliance (plan.md acceptance criteria), re-run on HEAD:

- Lock resolves `rubocop-eirvandelden (1.0.0)` at `66bb976d`, the SHA the step 3 commit message records; `Gemfile`, `.rubocop.yml` and `.rubocop_todo.yml` unchanged against `origin/main` → met.
- `rubocop --stdin` sample with `#: (String) -> String` exits 0 → met.
- No `rubocop:disable` or `rbs_inline: disabled` in the `.rb` diff → met.
- Invariant filter prints nothing; the `attr_*` pair check exits 0; the `.rake` diff adds only `#:` lines → met. The five value classes change only their member lists (split, with attribute types), the class header form, blank lines and signatures.
- `test/lib/core_rules/rulebook_test.rb` covers the three predicates, `keyword_init` and `license`; the monster builder value tests stay green → met.

Bugs: none. No runtime line changes outside the two block-to-subclass moves, which keep constant, members, `keyword_init: true` and method bodies.
Security: none. Comments and class headers only; no new input path.
Design: none beyond round 1.

Findings:

- None open. Untracked `bin/ci` stays out of the branch (dismissed in round 1).

## Round 3 — 2026-12-21T15:49:28Z — 4316d92

Scope: the nine commits after round 2 (fceca91 token test, e2efdf3 variant test, seven advisory gem commits d1ae255 to 4316d92), plus a re-run of every check on HEAD. No REVIEW.md at the repository root: the default passes applied (Bugs, Security, Compliance, Design).

Checks run: `bundle exec rubocop --parallel` → 1112 files, no offenses. `bundle exec bundler-audit check --update` → No vulnerabilities found. `bundle exec brakeman -q` → 0 security warnings, 0 errors. `bin/rails test` → 1481 runs, 0 failures, 0 errors, 0 skips. `bin/rails test:system` → 9 runs, 0 failures, 0 errors, 0 skips. A first run of the three new test files failed with `SQLite3::BusyException` because the coordinator's `delivery-evidence` test run used the same test database at that time; after that run ended, the same files passed (8 runs, 0 failures).

Compliance (plan.md revision 2), re-run on HEAD:

- `Gemfile` diff prints exactly `-gem "image_processing", "~> 1.2"`, `+gem "image_processing", "~> 2.3"`, `+gem "ruby-vips"` → met.
- Lock still holds `rubocop-eirvandelden (1.0.0)` at `66bb976d` → met.
- One commit per advisory gem, each lock diff names only its gem: crass 1.0.8 → 1.0.10, addressable 2.9.2 → 2.10.0, action_text-trix 2.1.19 → 2.1.21, rack 3.2.8 → 3.2.9, jwt 3.3.0 → 3.3.2, omniauth 2.3.1 → 2.4.3; image_processing 1.14.0 → 2.3.1 also drops `mini_magick` and adds `ruby-vips` to DEPENDENCIES → met. Order matches the plan (smallest risk first, the major last).
- `bundler-audit` reports No vulnerabilities found → met.
- Variant limits → `test/models/gallery/variant_formats_test.rb` (both named tests, 600 × 450 JPEG and GIF fixtures, assert width and height with `Vips::Image.new_from_buffer`), committed before any gem moved → met.
- Token still decodes with the secret and HS256 and carries the six payload keys → `test/integration/activeplay_virtual_table_token_test.rb`, committed before jwt moved; it restores `ACTIVEPLAY_SECRET` in teardown → met.
- Browser check of gallery and rich-text previews → `delivery-evidence status` lists `browser image-variants` as fresh at 4316d92 → recorded.
- No disable comment, no config edit; invariant filter prints nothing; `attr_*` pair check exits 0 → met.

Bugs: none. The gem commits change `Gemfile.lock` and `Gemfile` only; the two new tests touch no production code.
Security: none. The audit and Brakeman are clean; image_processing 2 keeps `Vips.block_untrusted` through Active Storage.
Design: none. Test names match the Proof list; the new tests follow the existing integration and model test helpers.

Findings:

- None open. Untracked `bin/ci` stays out of the branch (dismissed in round 1).
