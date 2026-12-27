# Review: fix-locale-test-leak

## Round 1 — 2026-12-23T18:25Z — b48d473e

- [ ] Nit: The guard message always says "locales", so a single missing locale reads "left I18n without the nl locales". Make the noun agree with the count, for example with `"locale".pluralize(missing.size)`, and keep the message test for two locales as it is — `test/test_helpers/translations_test_helper.rb:18` → fixed (Name a single missing locale in the singular)
- [ ] Nit: `unloaded_locales` reaches through `Rails.application.config.i18n` and through `I18n.backend` (Law of Demeter). `I18n::Config.new.available_locales` gives the same app locales, and `restore_translations` already relies on that, so the first chain can go; the backend reads have no facade on `I18n` and can stay — `test/test_helpers/translations_test_helper.rb:31` → fixed (Read the app locales from I18n::Config in the guard)

Notes, not findings:

- Bugs: none. `load_translations` runs before the gem's `around_action` (parent callbacks first), costs one `initialized?` check once loaded, and runs no query. The guard records into `failures` and never raises; `SetupAndTeardown` is prepended to `ActiveSupport::TestCase` in Rails 8.1.4.1, so the guard runs after every teardown callback, as the plan says. `ActiveJob::TestHelper` sits below the guard in the ancestor chain, so its cleanup runs before the guard, not after it; the plan's "below every module" wording is loose there, but the never-raise design still protects every module above it (system test helpers, `SchemaChangingTestHelper`).
- Security: none. The callback runs before `authenticate_admin!`, but it only loads translation files once per process, as any first page would.
- Compliance: every acceptance criterion has its test. AC1 and the eager path: `test_opening_the_jobs_dashboard_first_keeps_the_Dutch_and_Italian_translations`. AC2: the three existing jobs dashboard tests, unchanged. AC3: delivery evidence `full-60392` passed at b48d473e (a check, not a test, as the plan says). AC4: `test_names_the_test_that_loaded_the_translations_under_a_narrowed_config` (whole message) and `test_after_teardown_still_reports_when_the_base_teardown_recorded_an_error`. AC5: both "names the test that … loaded" tests assert "Spel" and "Gioco". AC6: `test_names_the_test_that_left_a_narrowed_I18n_config`. AC7: `test_passes_while_no_translation_is_loaded`. AC8: `test_passes_when_every_app_locale_is_loaded`. All nine tests named in Proof exist. No test was weakened, skipped or deleted.
- Design: Signatures signs both public methods of `TranslationsTestHelper`. The code carries no inline RBS, which matches the repository: `test/test_helpers/` has none, and private controller methods carry none either. No N+1 loop. GLOSSARY.md lists no `Avoid:` word.
- Checks: rubocop clean on the five changed files. Delivery evidence at b48d473e: `full-60392`, rubocop and brakeman pass; at af63b678 also `full-12345`, importer and system pass. `bundle-audit` fails on `bootsnap` 1.26.1 (GHSA-g89x-j74c-fw84, fix `>= 1.27.1`). That is pre-existing: this branch does not touch `Gemfile.lock`. Playbook rule 25 sends it to its own worktree and pull request.
- The reviewer's own test run collided with the coordinator's evidence loop on the shared SQLite test database (`database is locked`), so the reviewer stopped running tests and read the evidence instead. The `full-60392` run it overlapped still passed.

## Round 2 — 2026-12-23T18:28Z — 650b2b29

No findings.

Notes, not findings:

- Scope: this round reads the two fix commits, `5c25a7ed` and `650b2b29`, against round 1 and `plan.md`. The rest of the diff did not change after `b48d473e`.
- Bugs: none. `"locale".pluralize(missing.size)` gives "locale" for one locale and "locales" for more. The guard never builds the message for zero. `I18n::Config.new.available_locales` reads the `@@available_locales` class variable, which the I18n railtie sets from `config.i18n.available_locales` (`%i[en nl it]`, `config/application.rb:27`). So it returns the same list as before, and it never falls back to `backend.available_locales`, which would start a lazy load inside the guard. No test sets `I18n.available_locales=`, so nothing changes that class variable during the run. `to_sentence` calls `I18n.translate`, but only after `restore_translations`, and the teardown callback has already set `I18n.locale` back to the default.
- Security: none. Test code only, plus the unchanged controller callback.
- Compliance: the mapping from round 1 still holds. The new `test_names_a_single_missing_locale_in_the_singular` uses `ConfigWithoutItalian`, which overrides `available_locales_set`, so the shared `@@available_locales_set` cannot make it pass for the wrong reason. The two-locale message test is unchanged. No test was weakened, skipped or deleted.
- Design: the remaining `I18n.backend.initialized?` and `I18n.backend.available_locales` reads stay, as round 1 accepted: `I18n` has no facade for them. No new public method in app code. GLOSSARY.md lists no `Avoid:` word.
- Checks: `bin/rails test test/translations_test_helper_test.rb test/integration/jobs_dashboard_test.rb` gives 13 runs, 31 assertions, 0 failures, 0 errors. rubocop finds no offenses in the five changed files. The reviewer did not run the full suite, to avoid the SQLite lock collision from round 1. `deliver --check` checks the delivery evidence against HEAD.

## Round 3 — 2026-12-27T15:36Z — cf5e59b6

No findings.

Notes, not findings:

- Scope: the branch is current with `origin/main` (merge base `aedd96ea`, the tip of `origin/main` after the fetch). The app and test code is the same as in round 2. This round reads the three new lock file commits, `6fed79b0`, `42356ef8` and `cf5e59b6`, and the two plan commits against `plan.md`. The repository has no `REVIEW.md` or `REVIEW.local.md`, so the passes follow rounds 1 and 2: Bugs, Security, Compliance, Design.
- Bugs: none. Each gem commit changes one line of `Gemfile.lock` and nothing else: `bootsnap` 1.26.1 to 1.27.1, `puma` 7.2.3 to 7.2.5, `rdoc` 8.1.0 to 8.2.0. No dependency line changes, so `msgpack`, `nio4r`, `prism` and `rbs` stay where the plan's Integration points say. The lock file has no `CHECKSUMS` section to update. No file under `bin/` changed. `bin/rails runner` boots and prints 1.27.1, 7.2.5 and 8.2.0, so `rdoc` 8.2.0 loads through `sdoc` at boot without error.
- Security: `bundle exec bundle-audit check --update` (ruby-advisory-db `24f2693b`, updated 2026-12-26) reports no vulnerabilities. That clears the `bootsnap` advisory from round 1 and the `puma` and `rdoc` advisories that the plan added on 2026-12-27.
- Compliance: the three updates match Constraints and Decisions: one commit each, only `Gemfile.lock`, `puma` on a 7.2 patch at or above 7.2.4, `rdoc` at 8.2.0 within 8.x, and no other gem moved. The acceptance criteria for the code keep the test mapping from round 1. The `bundle-audit`, `puma-serves`, `bootsnap-precompile` and `seed-60392-replay` checks belong to delivery evidence; `deliver --check` checks it against HEAD.
- Design: no code changed since round 2. GLOSSARY.md lists no `Avoid:` word.
- Checks: `bin/rails test test/translations_test_helper_test.rb test/integration/jobs_dashboard_test.rb test/i18n_test.rb -f` gives 17 runs, 40 assertions, 0 failures, 0 errors. rubocop finds no offenses in the five changed Ruby files. The reviewer did not run the full suite, to avoid the SQLite lock collision from round 1.
