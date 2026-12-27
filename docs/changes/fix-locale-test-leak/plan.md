# Plan: Keep every locale's translations after a jobs dashboard request

Author: Claude (for Etienne van Delden). Status: accepted (2026-12-27). Type: bugfix. Delivery: autonomous. Codex: no.

## Problem

With some test orders, every Dutch and Italian translation is missing for the rest of the test run, and English still works. Seed 60392 on commit fd6b5a8 of `upgrade-rubocop-eirvandelden` gives 11 failures, for example `Translation missing: nl.domain.game` in `I18nTest`, `Translation missing: nl.sessions.create.signed_in` in `AuthenticationLocaleTest`, and humanized keys ("Title", "En") in the Dutch and Italian pages. Seed 12345 on the same commit is green. That commit only adds a pure test file, so the failures depend on test order, not on code.

The cause is not a test that forgets to restore state. A trace of the failing run (every I18n backend load and reload, logged with the running test's name) shows this:

- In development and test (`config.eager_load = false`), the I18n `Simple` backend loads all translation files lazily, on the first lookup of the process. Production has `config.eager_load = true`, so Rails loads the translations at boot there.
- The `mission_control-jobs` gem (1.3.1, the latest release) wraps every `/jobs` action in `MissionControl::Jobs::ApplicationController#set_current_locale`. That around_action replaces `I18n.config` with `MissionControl::Jobs::I18nConfig`, whose `available_locales` is `[:en]`, and puts the app's config back afterwards.
- `I18n::Backend::Simple#store_translations` skips every locale that is not in `I18n.available_locales` while `enforce_available_locales` is true (it is, in `config/application.rb`).
- So when the first lookup of the process happens inside a `/jobs` request, the backend stores English only and marks itself initialized. Dutch and Italian stay missing until the process restarts or the backend reloads.
- In the failing order, the first lookup happens in `JobsDashboardTest#test_admin_can_open_the_jobs_dashboard`, in the dashboard view (`number_converter`), with `available_locales=[:en]`. Every later Dutch or Italian test fails.

The same defect hits development: if the first page a developer opens after boot, or after a locale file edit, is `/jobs`, the app loses Dutch and Italian until the next restart.

## Proposed outcome

A `/jobs` request never narrows which locales the app has loaded. Every Dutch and Italian test passes in every test order, including seed 60392 on the fd6b5a8 test set. If a future test or request leaves the translations without one of the app's locales, the test suite fails that test by name, instead of failing unrelated tests later.

## Affected users and systems

- Developers and agents that run `bin/rails test`, locally and in CI: order-dependent red runs stop.
- Developers who open `/jobs` first in development: Dutch and Italian pages keep working.
- Admins who use `/jobs` in production: no visible change. Production already loads translations at boot, so the new callback costs one boolean check per request.
- `main`: #178 merged `upgrade-rubocop-eirvandelden`, with the fd6b5a8 test file, on 2026-12-23. `main` now has two more test files than fd6b5a8, so seed 60392 gives a different order there; the plan claims nothing about that order. The guard and the `/jobs` fix hold for every order.
- Developers and agents that run `bundle-audit` (locally and as delivery evidence; CI and `lefthook.yml` do not run it): `bootsnap` moves from 1.26.1 to 1.27.1, which clears GHSA-g89x-j74c-fw84 from the audit. The app has no runtime exposure: `Bundler.require` loads the library at every boot, but no file calls `Bootsnap.setup`, so no process enables or reads a bootsnap cache. The Docker build's `bootsnap precompile` step, the only place that writes one, starts from an empty cache (`.dockerignore` excludes `/tmp/*`), so the update changes no behaviour there either: it only clears the audit.
- Everyone who reaches the app over HTTP, production included: `puma` 7.2.3 to 7.2.4 or a later 7.2 patch, which clears five advisories (GHSA-r3wq-wqc8-m4pv, GHSA-rhp6-mwcq-4p4c, GHSA-9v95-fm6g-2gj5, GHSA-w67v-xw8r-x55m, GHSA-7q89-p6pc-544r). `puma` serves the app (`Procfile`, `Dockerfile` `CMD`, both with `-C config/puma.rb`) and serves the system tests as Capybara's default server. `config/puma.rb` sets no `ssl://` bind, no control app and no `log_requests`, so three of the five fixes (TLS options of a `localhost` cert bind, control server backtraces, `REMOTE_USER` escaping in the request log) do not change this app's behaviour; the error log escaping and the absolute-form request path fixes do.
- Every process that boots the app, production included: `rdoc` 8.1.0 to 8.2.0 or later within 8.x, which clears two Medium advisories in its preview and `ri` servers. `rdoc` is transitive through `irb` (`>= 4.0.0`) and `sdoc` (`>= 5.0`), but it loads at every boot: `gem "sdoc"` sits in the default group without `require: false`, `Bundler.require` requires `sdoc`, and `sdoc` requires `rdoc` (checked: `bin/rails runner` lists `rdoc-8.1.0/lib/rdoc.rb` in `$LOADED_FEATURES`). The app starts neither vulnerable server.

## Constraints

- Fix the leak at its source. Never skip, delete or weaken a test. Never pin a seed in CI (brainstorm decision).
- No new dependency. `mission_control-jobs` stays at 1.3.1, its latest release.
- Three gem updates, and only these, one commit each that changes only `Gemfile.lock`: `bootsnap` 1.26.1 to 1.27.1 or later (`bundle update bootsnap --conservative --minor`, done in `6fed79b0`), `puma` 7.2.3 to 7.2.4 or a later 7.2 patch (`bundle update puma --conservative --patch`), and `rdoc` 8.1.0 to 8.2.0 or later within 8.x (`bundle update rdoc --conservative --minor`). If Bundler moves any other gem, needs a major version, or leaves a gem below its fixed version, stop and report it as a `Decision needed:` line.
- Do not edit `config/environments/production.rb` or any deploy file.
- The code carries no RBS inline signature. The one new production method is private, so `rubocop-eirvandelden` 1.0.0 (on `main` since #178) does not ask for one, and it does not lint `test/` for signatures. The rebased branch passes it.
- The worktree has no `node_modules`, so asset-backed tests error before any change. Run `npm ci` once first. It installs the packages `package-lock.json` already pins and adds no dependency.
- Approved permissions under playbook rules 8, 9, 11, 12 and 13: rule 11, the three gem updates above only: `bootsnap` (Etienne, 2026-12-23), `puma` and `rdoc` (Etienne, 2026-12-27). The change has no new gem, no system tool, no migration and no deploy file.

## In scope

- `MissionControlController`, the app's base controller for `/jobs`: load every locale's translations before the gem narrows `I18n.config`.
- A regression test that opens `/jobs` on a backend with nothing loaded yet and then reads a Dutch and an Italian translation.
- A test-suite guard: after every test, if the translations are loaded but miss one of the app's locales, or `I18n.config` no longer offers every app locale, that test fails with its own name in the message, and the guard restores the app's config and reloads the translations so later tests are unaffected.
- Unit tests of the guard.
- `bootsnap` 1.26.1 to 1.27.1 in `Gemfile.lock`, so that `bundle-audit` is clean (Etienne folded it into this change, 2026-12-23).
- `puma` 7.2.3 to 7.2.4 (or a later 7.2 patch) and `rdoc` 8.1.0 to 8.2.0 or later within 8.x in `Gemfile.lock`, for the advisories added to ruby-advisory-db after the `bootsnap` audit (Etienne folded them into this change, 2026-12-27).

## Out of scope

- Changing or patching the `mission_control-jobs` gem, or reporting the bug upstream (an upstream issue would post as Etienne, which needs his own instruction).
- Translating the Mission Control pages: the gem renders them in English on purpose.
- Changing `config.eager_load` or any environment file.
- Other order-dependent failures, if any show up, unrelated to I18n.
- Any gem update other than `bootsnap`, `puma` and `rdoc`; `puma` 8.x; any change to the `Gemfile`, `config/boot.rb` or `config/puma.rb`.
- Turning bootsnap on at boot (`require "bootsnap/setup"`), or removing the unused precompile step from the `Dockerfile` (a deploy file).
- The `upgrade-rubocop-eirvandelden` change itself. It merged as #178 before this fix.

## Acceptance criteria

- When an admin opens the jobs dashboard as the very first request after boot, "domain.game" still reads "Spel" in Dutch and "Gioco" in Italian afterwards.
- The jobs dashboard still opens for an admin, and still redirects a signed-out visitor and a signed-in user to the admin login.
- The full suite with seed 60392, run on the fd6b5a8 test set, has no Dutch or Italian translation failure.
- A test that leaves the translations without Dutch or Italian fails with a message that names that test and the missing locales, for example `JobsDashboardTest#test_admin_can_open_the_jobs_dashboard left I18n without the nl and it locales`. This holds when the test's own teardown raises, too.
- After the guard reports such a test, the next test finds Dutch and Italian loaded again.
- A test that leaves `I18n.config` narrowed to English (for example the jobs dashboard's config) fails with its own name, and the next test finds Dutch and Italian available again.
- A test that never loads any translation, and leaves `I18n.config` offering every app locale, passes the guard.
- A test that leaves every app locale loaded passes the guard.
- A fresh `bundle exec bundle-audit check --update` reports no vulnerability.
- The app still boots, every suite stays green, and a local `bootsnap precompile app/ lib/` (the Dockerfile's step) still succeeds with `bootsnap` 1.27.1.
- `puma`, started with `config/puma.rb` as `Procfile` starts it (bound to localhost, in the test environment), still serves the app's home page and the admin login with status 200.

## Decisions

- Fix cityofbrass's order-dependent test failures in their own branch, in parallel with upgrade-rubocop-eirvandelden (Etienne, 2026-12-21) — the upgrade branch reproduces them, but they come from test order, not from the upgrade.
- Type bug, slug fix-locale-test-leak, delivery autonomous, Codex no: a fresh Claude critic reads the plan (Etienne, 2026-12-21) — no reason given beyond the campaign setup.
- Find the polluting test, then fix the leak at its source; never skip, delete or weaken a test, and never pin a seed in CI (Etienne, 2026-12-21) — the leak must stop, not be hidden.
- Regression proof: the failing seed passes, plus a test or helper that fails if the locale leaks again (Etienne, 2026-12-21) — so the fix cannot silently regress.
- Fold the `bootsnap` advisory fix into this change and approve the update under rule 11: one commit, `bundle update bootsnap --conservative --minor`, to 1.27.1 or later; any other gem that moves, or a major version, is a `Decision needed:` (Etienne, 2026-12-23) — after #178 fixed seven advisories, `bundle-audit` still failed on `bootsnap` 1.26.1 (GHSA-g89x-j74c-fw84), and delivery needs a clean audit.
- Fold the `puma` and `rdoc` advisory fixes into this change and approve both under rule 11: one commit per gem, `bundle update puma --conservative --patch` (stay on 7.x, 7.2.4 or later) and `bundle update rdoc --conservative --minor` (8.2.0 or later); any other gem that moves, or a major version, is a `Decision needed:` (Etienne, 2026-12-27) — after the `bootsnap` update, `bundle-audit` failed on advisories added to ruby-advisory-db after the `bootsnap` audit (puma on 2026-12-25, rdoc on 2026-12-23) against `puma` 7.2.3 and `rdoc` 8.1.0.

## Open questions

None.

## Design

### Domain terms

GLOSSARY.md holds no terms yet, so no avoided word applies. Working terms for this plan:

- **App locales**: the locales in `config.i18n.available_locales`: en, nl, it.
- **Lazy translations**: the I18n `Simple` backend before its first lookup (`initialized?` is false). It loads every translation file on that first lookup.
- **Narrowed I18n config**: `MissionControl::Jobs::I18nConfig`, in force during every `/jobs` action. Its `available_locales` is `[:en]`.
- **Jobs dashboard**: the Mission Control Jobs pages at `/jobs`, for admins only.

### Diagrams

Before: the first lookup of the process happens inside the narrowed config.

```mermaid
sequenceDiagram
  participant R as GET /jobs
  participant B as MissionControlController
  participant G as MissionControl::Jobs::ApplicationController
  participant S as I18n::Backend::Simple
  R ->> B: before_action authenticate_admin!
  R ->> G: around_action set_current_locale (I18n.config narrowed to en)
  G ->> S: first lookup from the dashboard view
  S ->> S: init_translations, stores en, skips nl and it
  G ->> R: app config restored, backend stays without nl and it
```

After: the base controller loads the translations under the app's config first.

```mermaid
sequenceDiagram
  participant R as GET /jobs
  participant B as MissionControlController
  participant G as MissionControl::Jobs::ApplicationController
  participant S as I18n::Backend::Simple
  R ->> B: before_action load_translations (app config: en, nl, it)
  B ->> S: I18n.eager_load!, init_translations unless initialized?
  R ->> B: before_action authenticate_admin!
  R ->> G: around_action set_current_locale (narrowed to en)
  G ->> S: lookups, backend already holds en, nl and it
```

```mermaid
classDiagram
  class MissionControlController {
    -load_translations()
    -authenticate_admin!()
  }
  class MissionControl_Jobs_ApplicationController {
    -set_current_locale()
  }
  class TranslationsTestHelper {
    +after_teardown()
    +assert_every_locale_loaded()
    -report_unloaded_locales()
    -unloaded_locales()
    -restore_translations()
  }
  class ActiveSupport_TestCase
  MissionControlController <|-- MissionControl_Jobs_ApplicationController : base_controller_class
  MissionControlController ..> I18n : eager_load!
  ActiveSupport_TestCase ..> TranslationsTestHelper : includes, after_teardown
  TranslationsTestHelper ..> I18n : backend.initialized?, backend.available_locales, available_locales, config=, reload!
```

### Signatures

The `#:` comments below are for this document only; the code carries plain comments (see Constraints).

`app/controllers/mission_control_controller.rb`: the admin-only base controller for Mission Control Jobs at `/jobs`. It loads every app locale before the gem narrows `I18n.config`.

```ruby
class MissionControlController < ActionController::Base
  include Authentication

  before_action :load_translations
  before_action :authenticate_admin!

  private
    # Mission Control narrows I18n.config to English during its actions. A first
    # lookup there would store English only, for the rest of the process.
    #: () -> void
    def load_translations
      I18n.eager_load!
    end
end
```

`test/test_helpers/translations_test_helper.rb` (new): fails the test that leaves the translations without an app locale, and reloads them.

```ruby
module TranslationsTestHelper
  # Runs after every teardown callback, even one that raised, so a leak is always
  # reported under the test that caused it. It records the failure instead of
  # raising, so every outer after_teardown still finishes its own cleanup.
  #: () -> void
  def after_teardown
    super
    report_unloaded_locales
  end

  #: () -> void
  def assert_every_locale_loaded
    missing = unloaded_locales
    return if missing.empty?

    restore_translations
    flunk "#{self.class.name}##{name} left I18n without the #{missing.to_sentence} #{"locale".pluralize(missing.size)}"
  end

  private
    #: () -> void
    def report_unloaded_locales
      assert_every_locale_loaded
    rescue Minitest::Assertion => error
      failures << error
    end

    # A locale is missing when the loaded translations lack it, or when I18n.config
    # no longer offers it. Translations that were never loaded lack nothing.
    #: () -> Array[Symbol]
    def unloaded_locales
      app_locales = I18n::Config.new.available_locales
      loaded = I18n.backend.initialized? ? I18n.backend.available_locales : app_locales
      app_locales - (I18n.available_locales & loaded)
    end

    # The config goes back first: once eager-loaded, the backend loads again at
    # once on reload!, under whatever config is active.
    #: () -> void
    def restore_translations
      I18n.config = I18n::Config.new
      I18n.reload!
    end
end
```

`I18n::Config.new` is the app's config: every `I18n::Config` reads the same class variables (`available_locales`, `default_locale`, `load_path`), which the I18n railtie set at boot. `I18n.config` itself is stored per fiber, and Minitest runs every test on one fiber, so a leaked config reaches every later test.

`test/test_helper.rb`: `include TranslationsTestHelper` inside the existing `class ActiveSupport::TestCase`, below the existing `teardown { I18n.locale = I18n.default_locale }`. The existing `Dir[test_helpers/*.rb]` require loads the new file.

Why `after_teardown` and not a `teardown` callback: `ActiveSupport::Testing::SetupAndTeardown` is prepended to `ActiveSupport::TestCase`, and its `after_teardown` runs every teardown callback, records an error from one of them without re-raising, and then calls `super`, which reaches this module. A `teardown` callback would be skipped when an earlier teardown callback raises, and the leak would then be blamed on the next test. `test/test_helpers/schema_changing_test_helper.rb` already uses the same `after_teardown` + `super` pattern. The guard must never raise out of `after_teardown`: this module sits below every module a test class mixes in, and those run cleanup after their own `super` (`ActiveJob::TestHelper#after_teardown` calls `disable_test_adapter`, in every integration and system test; `SchemaChangingTestHelper#after_teardown` clears the connection cache and column information). A raise would skip that cleanup and fail the next test. So `report_unloaded_locales` records the assertion in `failures`, the way `SetupAndTeardown#after_teardown` records a teardown error. In system tests, Rails' own `after_teardown` resets the Capybara sessions before it calls `super`, so the guard runs after the server is done with the test.

Not checked: cityofbrass declined Steep and rbs_rails (out of scope in the upgrade-rubocop-eirvandelden plan).

### Complexity

- Each `/jobs` request: 0 queries. `Simple#eager_load!` is one `initialized?` check once the translations are loaded.
- The first `/jobs` request of a process with lazy translations: one read of every translation file, the same read the first lookup would do anyway, moved earlier in the same request.
- Production: no added cost beyond the boolean check, because boot already eager-loads.
- Guard after each test: 0 queries and no file reads per test. It compares 3 locales against the stored and the offered locales, microseconds per test. On a leak it restores the config and reloads once.

### Invariants

- Whenever the translations are loaded, they hold every app locale (en, nl, it). Enforced by `MissionControlController#load_translations`, which runs before the gem's around_action because parent-class callbacks run before subclass callbacks, and the gem's controller inherits from `config.mission_control.jobs.base_controller_class` (`config/application.rb:40`).
- In the root suite (`bin/rails test`, `bin/rails test:system`) and the importer engine suite (`test:importer`, which requires the root `test/test_helper.rb`), a breach of the invariant above fails the test that caused it, and so does a test that leaves `I18n.config` without an app locale. Enforced by `TranslationsTestHelper#after_teardown`. The billing, entitybuilder, gallery, rulebuilder and worldbuilder engine suites boot their own dummy apps and never load the root helper, so the guard does not run there; activeplay, campaignmanager, report, storybuilder and support only `require "bundler/setup"` in their helpers.
- A guard failure never skips another `after_teardown`: the guard records its assertion in `failures` and never raises. Enforced by `TranslationsTestHelper#report_unloaded_locales`.
- The guard never fails a test whose translations were never loaded while `I18n.config` still offers every app locale: `unloaded_locales` then treats the backend as lacking nothing, and it reads the backend's locales only after `initialized?` is true. A narrowed `I18n.config` fails the test whether or not the translations were loaded.

### Alternatives

- **A. Narrow fix only** (the `before_action`, plus the regression test). Smallest change. It does not tell anyone which test caused a future leak of another kind. Rejected on its own: the brainstorm asks for a test or helper that fails if the locale leaks again, and only a guard catches a leak from a new source.
- **B. Narrow fix plus a guard after each test** (chosen). The `before_action` removes the cause in every environment. The guard turns "11 unrelated tests fail later, depending on the seed" into "the polluting test fails, by name", and repairs the state so the failure does not spread. Cost: one small helper and a per-test check of microseconds.
- **C. Eager-load translations at boot** (an initializer, `config.after_initialize { I18n.eager_load! }`, or `config.eager_load = true` in `test.rb`). Rejected: it hides the hazard instead of removing it. The suite would stop exercising the lazy path that development uses, a new backend object would still lose Dutch and Italian under `/jobs`, and it depends on its order against the I18n railtie's own initializer.
- **D. Patch the gem** (override `set_current_locale`, or prepend into `MissionControl::Jobs::I18nConfig`). Rejected: it couples the app to the gem's internals across a gem boundary, for no gain over B.

## Design decisions

- The brainstorm expected a test that forgets to restore state. The trace shows the source is the `/jobs` request path in a gem, so "fix at its source" lands in the app's own `MissionControlController`, which the gem's controller inherits from. This is production code, but production behaviour does not change: production already loads translations at boot. It also fixes the same bug in development.
- The regression test swaps in a fresh `I18n::Backend::Simple` instead of calling `I18n.backend.reload!`. In i18n 1.15.2, `Base#reload!` loads again at once when the backend was eager-loaded before, so after any earlier `/jobs` test a `reload!` would load under the app config and the test would pass for the wrong reason. The swap happens after `sign_in`, right before `get "/jobs"`, so the first lookup on the fresh backend is inside the `/jobs` request. An `ensure` puts the original backend back, so a red run does not pollute later tests.
- `load_translations` is declared before `authenticate_admin!`, so the invariant holds on every `/jobs` request, including one that is then redirected.
- The guard compares against `I18n::Config.new.available_locales`, the app locales the I18n railtie set from `config.i18n.available_locales` (`[:en, :nl, :it]`, checked in the test environment; changed from `Rails.application.config.i18n` in review round 1, Law of Demeter), and intersects it with both the loaded locales and `I18n.available_locales`. A test that leaks a narrowed `I18n.config` is therefore caught even when the translations are complete.
- The guard records its failure instead of raising it (see Signatures), so the cleanup of `ActiveJob::TestHelper` and `SchemaChangingTestHelper` still runs after a leak.
- The guard restores the config and reloads before it fails, in that order. Without the repair, one leak would fail every later test, which is the noise this change removes. The config must go back first: after any `/jobs` request the shared backend is eager-loaded, and `Base#reload!` then loads again at once, under whatever config is active.

## Integration points

- `mission_control-jobs` 1.3.1: `MissionControl::Jobs::ApplicationController#set_current_locale` and `MissionControl::Jobs::I18nConfig`. Read, not changed.
- `config.mission_control.jobs.base_controller_class = "MissionControlController"` in `config/application.rb`. Read, not changed.
- i18n 1.15.2: `I18n.eager_load!`, `I18n.reload!`, `I18n::Backend::Simple#initialized?`, `#available_locales`, `#store_translations`.
- `bootsnap`: `Gemfile` lists it as `gem "bootsnap", ">= 1.4.4"`, so `Bundler.require` loads the library, but `config/boot.rb` requires only `bundler/setup` and `logger`, and no file calls `Bootsnap.setup`. The `Dockerfile` runs `bundle exec bootsnap precompile app/ lib/` (line 43), which writes a cache that nothing reads. Loading the library at boot loads `bootsnap/compile_cache` and `bootsnap/load_path_cache` but enables neither. Read, not changed. 1.27.1 keeps the `msgpack (~> 1.5)` requirement that 1.26.1 has, and the lock file holds `msgpack` 1.8.7.
- `puma`: `gem "puma"` (unpinned) in `Gemfile`; `config/puma.rb` sets threads, `port`, `plugin :tmp_restart`, optional `plugin :solid_queue` and `pidfile`. 7.2.4 keeps the `nio4r (~> 2.0)` requirement; the lock file holds `nio4r` 2.7.5. Read, not changed.
- `rdoc`: transitive through `irb` 1.18.0 (`rdoc (>= 4.0.0)`) and `sdoc` 2.6.5 (`rdoc (>= 5.0)`), and loaded at every boot through `Bundler.require` → `sdoc` → `rdoc`. 8.2.0 keeps 8.1.0's requirements (`erb`, `prism >= 1.6.0`, `rbs >= 4.0.0`, `tsort`); the lock file holds `prism` 1.9.0 and `rbs` 4.2.0. Read, not changed.

## Files that change

- `test/integration/jobs_dashboard_test.rb` — one new regression test; the three existing tests stay as they are.
- `app/controllers/mission_control_controller.rb` — `before_action :load_translations` and the private `load_translations` method.
- `test/translations_test_helper_test.rb` (new) — unit tests of `TranslationsTestHelper#assert_every_locale_loaded`. It sits at the root of `test/`, like `test/application_system_test_case_test.rb`, because `test/test_helper.rb` requires every file in `test/test_helpers/`.
- `test/test_helpers/translations_test_helper.rb` (new) — the guard.
- `test/test_helper.rb` — `include TranslationsTestHelper` in `ActiveSupport::TestCase`.
- `Gemfile.lock` — `bootsnap` 1.26.1 to 1.27.1, `puma` 7.2.3 to 7.2.x (x ≥ 4), `rdoc` 8.1.0 to 8.2.0 or later within 8.x, nothing else; three commits.

## Order of work

1. Run `npm ci` in the worktree if `node_modules` is missing. Run `bin/rails test test/integration/jobs_dashboard_test.rb` and confirm the three existing tests pass.
2. Done once, on 2026-12-23 before #178 merged; do not run it again as written, because `test/lib/core_rules/rulebook_test.rb` is now tracked and its `rm` would delete it. To replay it, export `4f730c5` (the `main` this step ran on) with `git archive` into a scratch directory outside the worktree, write the fd6b5a8 file there and run the same two seed runs; the delivery records that replay as `delivery-evidence` `seed-60392-replay`. The original step: Seed check, before any new test exists (new tests change the order a seed gives, so this is the only state in which seed 60392 replays the failing order). Add the fd6b5a8 test file as a temporary, uncommitted file: `git show fd6b5a8:test/lib/core_rules/rulebook_test.rb > test/lib/core_rules/rulebook_test.rb`.
   - Run `bin/rails test --seed 60392`. Expect 1478 runs with exactly the 11 Dutch and Italian failures (`I18nTest`, `FooterTest`, `PasswordsMailerTest`, `AdminUsersTest`, `AuthenticationLocaleTest`, `LocaleSettingsTest`) and 0 errors. If the run shows anything else, stop and report it.
   - Add only the `before_action :load_translations` line and its private method to `MissionControlController` (see Signatures), uncommitted. Run `bin/rails test --seed 60392` again. Expect 1478 runs, 0 failures, 0 errors.
   - Undo both: `git checkout -- app/controllers/mission_control_controller.rb` and `rm test/lib/core_rules/rulebook_test.rb`. `git status` is clean again.
   - This is a probe, not the fix: the fix is committed in step 4, after its regression test failed in step 3.
3. Write the regression test "opening the jobs dashboard first keeps the Dutch and Italian translations" in `test/integration/jobs_dashboard_test.rb`: `sign_in admins(:dan)`, keep `I18n.backend`, set `I18n.backend = I18n::Backend::Simple.new`, `get "/jobs"`, `assert_response :success`, assert `I18n.t("domain.game", locale: :nl)` is "Spel" and `I18n.t("domain.game", locale: :it)` is "Gioco", and put the kept backend back in `ensure`. Run it. Watch it fail with `"Translation missing: nl.domain.game"` (this was confirmed during planning, from a scratch copy of the test).
4. Add `before_action :load_translations` above `before_action :authenticate_admin!` in `MissionControlController`, with the private method. Run the file again: all four tests pass. Commit the test and the fix together.
5. Write `test/translations_test_helper_test.rb` with the eight unit tests named under Proof (review round 1 added a ninth, for the singular message). Run it and watch it fail on the missing `TranslationsTestHelper`.
6. Add `test/test_helpers/translations_test_helper.rb` and the include in `test/test_helper.rb`. Run the helper test, the jobs dashboard test and `test/i18n_test.rb`: green. Commit.
7. Run `bin/rails test` (full suite, random seed), `bin/rails test --seed 12345` and `bin/rails test --seed 60392`. All three green: 0 failures, 0 errors, no guard failure.
8. Run `bin/rails test:importer` once: green, no guard failure.
9. Run `bin/rails test:system`, `bundle exec rubocop` and `bin/brakeman` (or `bundle exec brakeman`). All green.
10. Done in `6fed79b0` (2026-12-27). Run `bundle update bootsnap --conservative --minor`. Check `git diff Gemfile.lock`: only the `bootsnap` version (and its checksum line, if the lock file has a `CHECKSUMS` section) changes, to 1.27.1 or later. If any other gem moves, Bundler needs a major version, or `bootsnap` stays below 1.27.1 (for example from mirror lag on `gem.coop`), undo the lock file change and report a `Decision needed:` line. Run `bi` so the worktree uses the new gem. `bi` runs `bundle lock` and `bin/rails app:update:bin`, so check `git diff Gemfile.lock` and `git status` again after it: still only the `bootsnap` line in the lock file, and no new or changed file under `bin/` (revert any). Then commit `Gemfile.lock` alone.
11. Done on 2026-12-27, except a clean audit, which moves to step 14: `bundle-audit` then flagged `puma` and `rdoc`. Run `bundle exec bundle-audit check --update`: no vulnerability. Run `bin/rails runner 'puts Bootsnap::VERSION'`: it boots and prints 1.27.1. Run `bundle exec bootsnap precompile --cache-dir <scratch dir> app/ lib/`, the Dockerfile's step pointed at a scratch cache directory: it exits 0. Run steps 7 to 9 again on the new lock file: all green.
12. Run `bundle update puma --conservative --patch`. Then follow step 10's checks with `puma` in place of `bootsnap`: only the `puma` line changes, to 7.2.4 or a later 7.2 patch; `bi`; the same recheck of `Gemfile.lock` and `bin/`; any other outcome is a `Decision needed:`. Commit `Gemfile.lock` alone.
13. Run `bundle update rdoc --conservative --minor`. The same checks: only the `rdoc` line changes, to 8.2.0 or later within 8.x. Commit `Gemfile.lock` alone.
14. Run `bundle exec bundle-audit check --update`: no vulnerability, recorded as `delivery-evidence` `bundle-audit`. Start `RAILS_ENV=test bundle exec puma -C config/puma.rb -b tcp://127.0.0.1:<free port>`, request `/` and `/admins/login` with `curl`, expect status 200 for both, then stop that process. The test environment uses the test database the suites already built, so no database command runs (the worktree has no development database, and creating one would need `db:prepare`, which loads a schema: rule 9). The `-b` bind keeps it on localhost; check with `lsof -a -p <puma pid> -nP -iTCP -sTCP:LISTEN` that this process listens on `127.0.0.1` only (the test database keeps fixture logins, so the bind is the safeguard); record it as `delivery-evidence` `puma-serves`. Run steps 7 to 9 again: all green (the system tests run on the new `puma`).

## Risks

- The fix depends on callback order across the gem boundary: the base controller's `before_action` must run before the gem's `around_action`. A gem release that uses `prepend_around_action`, or a change of `base_controller_class`, would break it silently in the app. The regression test would then fail, so the suite still catches it.
- Another gem or engine that narrows `I18n.config` the same way is not prevented by this fix. The guard catches it in any test that triggers it.
- The guard adds a check after every test of the root suite, the system tests and the importer engine suite, but not to the engine suites with their own dummy apps (see Invariants). A future test that changes the app locales or `I18n.config` on purpose must restore them, or the guard fails it. That is the intended contract. In system tests `Capybara.reset_sessions!` runs before the teardown callbacks, so the guard does not race the server thread.
- `bootsnap` 1.27 changes how the precompile keys its cache (relative to an inferred `Bootsnap.app_root`), and 1.27 drops YAML caching for Psych below 4 (Ruby 4.0 ships Psych 5). The app never reads the cache, so neither change reaches runtime. The one exposure is the Docker build's precompile step: if 1.27.1 broke it, the image build would fail. Step 11 runs that step on a scratch cache directory. The test suites do not run bootsnap code; they prove only that the app still loads the gem.
- `puma` serves production. 7.2.4 escapes control characters in error log lines (the request log it also escapes is off here: no `log_requests`) and keeps an absolute-form request path as the client sent it; a log parser that expected raw bytes would see escapes, and nothing in this repository parses `puma` logs. It is a patch release on the same 7.2 line. Step 14 starts `puma` with `config/puma.rb` and the system tests run on it; not covered is the production container on Linux, which the delivery records as a limitation, like the `bootsnap` precompile.
- `rdoc` 8.2.0 is a minor release, and it loads at every boot through `sdoc`, production included. A load-time break would fail the boot: step 14's `puma` run and the reruns of steps 7 to 9 boot the app on it. No test covers documentation generation (`rake doc:rails`).
- The guard assumes the `Simple` backend (`initialized?`). The test environment uses `I18n::Backend::Simple` (checked). Another backend would raise `NoMethodError`, which is loud, not silent.
- The seed 60392 reproduction needed the fd6b5a8 test file, which was not on `main` when step 2 ran (2026-12-23, before #178 merged). The check added it as a temporary, uncommitted file. Since #178, `test/lib/core_rules/rulebook_test.rb` is tracked on `main`, so step 2 must not run again as written: its `git show … >` and `rm` would change a tracked file. Step 11 reruns only steps 7 to 9, and seed 60392 there runs on the merged test set. During planning the same order was reproduced on `main` by injecting a copy of that file at its sorted position, and the trace pointed at `JobsDashboardTest#test_admin_can_open_the_jobs_dashboard`. With the callback and a copy of the guard patched in from outside the worktree, the same order logged no `Translation missing` and no guard hit. That worktree had no `node_modules`, so asset errors still failed many pages; step 2 repeats the check with assets present.

## Proof

- When an admin opens the jobs dashboard as the very first request after boot, "domain.game" still reads "Spel" in Dutch and "Gioco" in Italian afterwards → `test/integration/jobs_dashboard_test.rb` `test_opening_the_jobs_dashboard_first_keeps_the_Dutch_and_Italian_translations`
- The jobs dashboard still opens for an admin, and still redirects a signed-out visitor and a signed-in user → `test/integration/jobs_dashboard_test.rb` `test_admin_can_open_the_jobs_dashboard`, `test_signed_out_visitor_is_redirected_to_the_admin_login`, `test_user_cannot_open_the_jobs_dashboard` (unchanged)
- The full suite with seed 60392 on the fd6b5a8 test set has no Dutch or Italian translation failure → check: Order of work step 2, run on `4f730c5` plus the fd6b5a8 test file and no other new test, replayed from a `git archive` export and recorded as `delivery-evidence` `seed-60392-replay` (the step 7 `full-60392` run, with the new tests in place, is not this proof). Without the fix: 1478 runs, exactly the 11 Dutch and Italian failures, 0 errors. With only `load_translations` added: 1478 runs, 0 failures, 0 errors for the whole run.
- A test that leaves the translations without Dutch or Italian fails with a message that names that test and the missing locales → `test/translations_test_helper_test.rb` `test_names_the_test_that_loaded_the_translations_under_a_narrowed_config` (the pre-fix `/jobs` state: a lazy first lookup under the narrowed config)
- After the guard reports such a test, the next test finds Dutch and Italian loaded again → `test/translations_test_helper_test.rb` `test_names_the_test_that_loaded_the_translations_under_a_narrowed_config` and `test_names_the_test_that_eager_loaded_the_translations_under_a_narrowed_config` (both assert "Spel" and "Gioco" after the failed guard; the second covers the eager reload path)
- The guard still names the leaking test when that test's own teardown raises → `test/translations_test_helper_test.rb` `test_after_teardown_still_reports_when_the_base_teardown_recorded_an_error`
- Invariant: a guard failure never skips another `after_teardown`, enforced by `TranslationsTestHelper#report_unloaded_locales` → `test/translations_test_helper_test.rb` `test_after_teardown_records_the_leak_and_lets_outer_teardowns_finish`
- A test that never loads any translation, and leaves `I18n.config` offering every app locale, passes the guard → `test/translations_test_helper_test.rb` `test_passes_while_no_translation_is_loaded`
- A test that leaves every app locale loaded passes the guard → `test/translations_test_helper_test.rb` `test_passes_when_every_app_locale_is_loaded`
- A test that leaves `I18n.config` narrowed to English fails by name, and the next test finds Dutch and Italian available again → `test/translations_test_helper_test.rb` `test_names_the_test_that_left_a_narrowed_I18n_config`
- A fresh `bundle exec bundle-audit check --update` reports no vulnerability → check: Order of work step 14, recorded as `delivery-evidence` `bundle-audit`.
- The app still boots with `rdoc` 8.2.0, which loads at every boot through `sdoc` → check: Order of work step 14 (the `puma-serves` run and the reruns of steps 7 to 9, recorded as evidence).
- `puma` still serves the home page and the admin login with status 200 → check: Order of work step 14, recorded as `delivery-evidence` `puma-serves`; the system tests, which run on `puma`, recorded as `system`. Not covered: the production container on Linux, recorded as a limitation.
- The app still boots, every suite stays green, and a local `bootsnap precompile app/ lib/` still succeeds with `bootsnap` 1.27.1 → check: Order of work step 11 (`bin/rails runner`, `bootsnap precompile` on a scratch cache directory recorded as `delivery-evidence` `bootsnap-precompile`, then the full suite with seeds 60392 and 12345, the importer suite and the system tests). A lock file change has no test of its own. Not covered: the Linux image build, which compiles 1.27.1's C extension under `RAILS_ENV=production`. The delivery records that as a limitation (`delivery-evidence note --limitation`), so the PR body says the Docker build did not run.
- Query count: the `/jobs` callback runs no query → not tested separately: `load_translations` calls only `I18n.eager_load!`, which reads files, not the database; the diff review confirms it.
- Invariant: whenever the translations are loaded they hold en, nl and it, enforced by `MissionControlController#load_translations` → `test/integration/jobs_dashboard_test.rb` `test_opening_the_jobs_dashboard_first_keeps_the_Dutch_and_Italian_translations`
- Invariant: in the root and importer suites a breach fails the test that caused it, enforced by `TranslationsTestHelper#after_teardown` → `test/translations_test_helper_test.rb` `test_names_the_test_that_loaded_the_translations_under_a_narrowed_config`, `test_names_the_test_that_left_a_narrowed_I18n_config`, plus the full suite runs with no guard failure (Order of work steps 7 and 8).

Per changed file, the unit tests expected, named as behaviour:

- `test/test_helpers/translations_test_helper.rb`: `TranslationsTestHelper#after_teardown` records the leak and lets outer teardowns finish; still reports when the base teardown recorded an error; records nothing when every locale is loaded (`test_after_teardown_records_nothing_when_every_locale_is_loaded`). `TranslationsTestHelper#assert_every_locale_loaded` names the test that loaded the translations under a narrowed config, and reloads them; does the same after an eager load under a narrowed config; names the test that left a narrowed `I18n.config`, and restores it; passes when every app locale is loaded; passes while no translation is loaded; names a single missing locale in the singular (`test_names_a_single_missing_locale_in_the_singular`, added for review round 1).
- `app/controllers/mission_control_controller.rb`: covered by the integration tests above; its new method is private and gets no test of its own.

Test setup: fixtures `admins(:dan)` and `users(:dan)`, `sign_in` from `SessionTestHelper`. The helper test keeps `I18n.config` and `I18n.backend` in `setup` and puts both back in its own `teardown`. Leaks are built for real, not faked. The lazy test reproduces what a `/jobs` request did before the fix: swap in `I18n::Backend::Simple.new`, set `I18n.config = MissionControl::Jobs::I18nConfig.new`, look up `I18n.t("domain.game")`, and put the app's config back. The eager test does the same with `I18n.eager_load!` instead of the lookup, which stores English only and marks the backend eager-loaded, so the guard's `reload!` loads again at once; this is the path the shared backend takes once any `/jobs` request has run with the fix. In both, `assert_raises(Minitest::Assertion) { assert_every_locale_loaded }`, then assert "Spel" and "Gioco"; the lazy test also compares the whole message. For the narrowed-config test, load the translations, leave `MissionControl::Jobs::I18nConfig.new` in place, and assert that the guard fails and that `I18n.available_locales` is `[:en, :nl, :it]` afterwards. The gem's own `I18nConfig` class is used on purpose, because a hand-made `I18n::Config` subclass shares the `@@available_locales_set` class variable and could pass for the wrong reason. The three `after_teardown` tests use a small host class inside the test file that is not a `Minitest::Runnable`, so Minitest does not run it as a test: a plain base class that includes `Minitest::Assertions` and defines `assertions`, `failures`, `name` and an `after_teardown` that can record a given error; a subclass that includes `TranslationsTestHelper`; and an outer subclass whose `after_teardown` sets a flag after `super`. All eight helper tests (nine since review round 1) passed during planning from a scratch copy of this helper, and a scratch test class that included both `TranslationsTestHelper` and `SchemaChangingTestHelper` was failed by name with its cleanup intact.

---
Domain skills applied: systematic-debugging, rails-testing, software-design, object-oriented-design.

## Critique

### Round 1 (Claude opus, fresh session)

- The seed 60392 check ran after new tests were added, which changes the order a seed gives, so a green run proved nothing; it also grepped only chosen classes and claimed 1478 runs in both states → fixed (Order of work step 2 runs the seed check on `main` plus the temporary fd6b5a8 file before any new test exists: first without the fix, expecting exactly the 11 failures, then with only `load_translations`, expecting 0 failures and 0 errors for the whole run; the run count applies only to that state)
- The guard neither detected nor repaired a leaked narrowed `I18n.config`, and after an eager load its `reload!` would load English only again under that config → fixed (`unloaded_locales` also intersects with `I18n.available_locales`; the new private `restore_translations` sets `I18n::Config.new` before `I18n.reload!`; new acceptance criterion and unit test `test_names_the_test_that_left_a_narrowed_I18n_config`; checked from a scratch copy of the helper)
- The unit test of the repair used a lazy fresh backend, so it never exercised the eager reload path the real suite runs in → fixed (the test calls `I18n.eager_load!` under the narrowed config, then asserts the guard fails and "Spel" and "Gioco" afterwards; passed from a scratch copy)
- "The guard adds a teardown to every test" overstated its reach: five engine suites boot their own dummy apps and never load the root helper → fixed (Invariants and Risks name the exact scope: root suite, system tests and the importer suite; checked against every `engines/*/test/test_helper.rb`)

### Round 2 (Claude opus, fresh session)

- The no-load invariant and criterion contradicted the narrowed-config criterion, because a narrowed config fails the guard even with nothing loaded, and the message spoke of missing translations when only the config was narrowed → fixed (the invariant and the criterion now say "while `I18n.config` still offers every app locale"; the message reads `left I18n without the nl and it locales`, true for both causes)
- The unit test's eager-load recipe matched neither the pre-fix `/jobs` request (a lazy first lookup) nor the fixed one, so the leak the guard exists for was never exercised → fixed (a fifth test, `test_names_the_test_that_loaded_the_translations_under_a_narrowed_config`, builds the lazy pre-fix state; the eager test stays for the eager reload path; the wrong "as a `/jobs` request does" is gone; all five passed from a scratch copy)
- A `teardown` callback guard is skipped when an earlier teardown callback raises, so a leak would be blamed on the next test → fixed (the guard runs from `after_teardown` after `super`, the pattern `schema_changing_test_helper.rb` uses; Signatures explain why; the include goes below the existing locale teardown; a scratch test whose own teardown raised was still failed by name)

### Round 3 (Claude opus, fresh session)

- A `flunk` raised out of the guard's `after_teardown` would skip the cleanup that outer hooks run after their own `super` (`ActiveJob::TestHelper` disables the test adapter, `SchemaChangingTestHelper` clears caches), so the next test would fail → fixed (the private `report_unloaded_locales` rescues the `Minitest::Assertion` and records it in `failures`, as `SetupAndTeardown#after_teardown` does; new invariant and design decision; checked from scratch with `SchemaChangingTestHelper` included)
- `after_teardown` is public but had no unit test, and the "own teardown raises" criterion rested on a discarded scratch test → fixed (three `after_teardown` tests on a non-runnable host class: records the leak and lets outer teardowns finish, still reports after a recorded base error, records nothing when every locale is loaded; the Proof lines name them; step 5 now writes eight tests)

### Round 4 (Claude opus, fresh session)

No findings.

### Round 5 (Claude opus, fresh session, widened plan for bootsnap)

- Integration points claimed `config/boot.rb` requires `bootsnap/setup`, but it requires only `bundler/setup` and `logger`, and no file calls `Bootsnap.setup` → fixed (Integration points now say `Bundler.require` loads the library, nothing enables the cache, and the Dockerfile precompile is the only bootsnap code that runs; checked with a repository search)
- The bootsnap risk discussed runtime cache keying, owners and a slower first boot, which never apply, and misstated who owns `tmp/` → fixed (the risk now names the Docker build's precompile step as the one exposure, and drops the owner claim)
- Step 11 and Proof proved only that the gem loads, never the precompile step that actually runs bootsnap code → fixed (step 11 runs `bootsnap precompile --cache-dir <scratch dir> app/ lib/`, recorded as `bootsnap-precompile` evidence; the acceptance criterion and Proof line name it)
- Affected users overstated the fix as covering every environment that boots the app → fixed (it now says the update clears the audit and hardens the Docker build's precompile; the app has no runtime exposure; enabling bootsnap at boot is out of scope)
- Step 10 did not stop when `bootsnap` stays at 1.26.1, for example from mirror lag on `gem.coop` → fixed (that outcome is a `Decision needed:` too)

### Round 6 (Claude opus, fresh session, widened plan for bootsnap)

- Affected users said the update hardens the Docker precompile, but that step starts from an empty cache (`.dockerignore` excludes `/tmp/*`) and no process reads the cache, so the update changes no behaviour and only clears the audit → fixed (the line now says so)
- The acceptance criterion and Proof claimed the Docker build's precompile still succeeds, but step 11 runs only a local copy and never the Linux image build → fixed (the criterion and Proof say a local `bootsnap precompile`; the Linux image build is a recorded limitation in the PR body)

### Round 7 (Claude opus, fresh session, widened plan for bootsnap)

- Step 10 checked the lock file before `bi`, which runs `bundle lock` and `bin/rails app:update:bin`, so the commit could hold an unchecked lock file or new binstubs → fixed (step 10 checks `git diff Gemfile.lock` and `git status` again after `bi`, reverts any change under `bin/`, then commits the lock file alone)
- Affected users called the precompile "the only bootsnap code that runs", but `Bundler.require` loads `bootsnap/compile_cache` and `bootsnap/load_path_cache` at every boot → fixed (Affected users and Integration points now say the library loads but no process enables or reads a cache, and the precompile is the only place that writes one)

### Round 8 (Claude opus, fresh session, widened plan for bootsnap)

- Affected users said twice that no process reads a bootsnap cache, once from before the Round 7 fix → fixed (the two clauses are one sentence)

### Round 9 (Claude opus, fresh session, widened plan for bootsnap)

- Affected users named CI as a `bundle-audit` runner, but `.github/workflows/ci.yml` and `lefthook.yml` do not run it → fixed (the line names developers and agents, locally and as delivery evidence, and says CI and lefthook do not run it)

### Round 10 (Claude opus, fresh session, widened plan for bootsnap)

- Affected users, Out of scope and Risks still treated `upgrade-rubocop-eirvandelden` as an open branch and the fd6b5a8 test file as absent from `main`, but #178 merged both, so step 2 would now change a tracked file → fixed (the three lines state the facts after #178; Risks says step 2 ran before #178 and must not run again as written, and step 11 reruns only steps 7 to 9)

### Round 11 (Claude opus, fresh session, widened plan for bootsnap)

- Affected users claimed `main` now fails with seed 60392, but `main` has two more test files than fd6b5a8, so that seed gives another order there → fixed (the line claims nothing about that order; the fix and the guard hold for every order)
- Step 2 still read as runnable, and since #178 its `rm` would delete a tracked file → fixed (step 2 is marked done once before #178, says not to run it as written, and names the safe replay from a `git archive` export of `4f730c5`)
- The seed 60392 criterion had no checkable record: no evidence entry held the step 2 runs, and `review.md` leaned on the step 7 `full-60392` run → fixed (the replay ran from a `git archive` export of `4f730c5` plus the fd6b5a8 file: 1478 runs and the 11 Dutch and Italian failures without the fix, 1478 runs and 0 failures with only `load_translations`; recorded as `delivery-evidence` `seed-60392-replay`, which the Proof line now names)

### Round 12 (Claude opus, fresh session, widened plan for bootsnap)

- Signatures and a design decision still showed the guard before review round 1 (`Rails.application.config.i18n`, always "locales"), and step 5 and Test setup said eight helper tests where there are nine → fixed (Signatures match the code, the design decision names `I18n::Config.new.available_locales`, and both counts mention the ninth test)

### Round 13 (Claude opus, fresh session, widened plan for bootsnap)

No findings.

### Round 14 (Claude opus, fresh session, widened plan for puma and rdoc)
- Step 14 started `puma` in development, but the worktree has no development database, so `migration_error = :page_load` would answer both pages with a 500 → fixed (step 14 runs `bin/rails db:prepare` first, which creates and seeds a development database in this worktree only)
- The impact line and the `puma` risk counted the `REMOTE_USER` request-log fix as effective, but `config/puma.rb` does not set `log_requests` → fixed (three of the five fixes do not apply here; the risk names only the error log escaping)
- Step 14's `bin/rails db:prepare` loads a schema and seeds, which rule 9 names and the plan never approved → fixed (step 14 starts `puma` with `RAILS_ENV=test` on the test database the suites already built; no database command runs)
- Step 14's `puma` listened on every interface through `config/puma.rb`'s `port`, with seeded admin logins → fixed (the command adds `-b tcp://127.0.0.1:<free port>`, and `lsof` confirms no other address listens; the bind is the safeguard, because the test database keeps fixture logins)
- A Round 14 fix note said the test environment has no seeded logins, but the test database keeps fixture logins → fixed (the note and step 14 name the 127.0.0.1 bind as the safeguard)
- Step 14's `lsof` listed every socket on the machine, so it could not show where this `puma` listens → fixed (`lsof -a -p <puma pid>`)
- The plan said the `puma` and `rdoc` advisories were published after 2026-12-23, but they were published earlier and added to ruby-advisory-db later → fixed (In scope and Decisions say added to ruby-advisory-db after the `bootsnap` audit, with the dates)
- The `rdoc` target range differed between sections → fixed (8.2.0 or later within 8.x everywhere)
- The plan called `rdoc` runtime-free, but `gem "sdoc"` is in the default group, so `Bundler.require` loads `sdoc` and with it `rdoc` at every boot, production included → fixed (Affected users, Integration points and the risk say so, checked with `bin/rails runner`; a Proof line names the boot checks of step 14 that cover it)

### Round 15 (Claude opus, fresh session, widened plan for puma and rdoc)

No findings.
