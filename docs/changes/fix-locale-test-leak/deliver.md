# Delivery account: fix-locale-test-leak

## Behaviour delivered

- Opening the Mission Control jobs dashboard (`/jobs`) first no longer leaves I18n with English only. `MissionControlController` runs `before_action :load_translations` (`I18n.eager_load!`) before Mission Control narrows `I18n.config` to English, so Dutch and Italian pages keep their translations for the rest of the process.
- `TranslationsTestHelper` checks after every test that I18n still holds every app locale. A test that leaves a locale unloaded fails with its own name and the missing locales, and the helper restores the translations, so no later test fails in its place.
- `bootsnap` 1.26.1 → 1.27.1, `puma` 7.2.3 → 7.2.5 and `rdoc` 8.1.0 → 8.2.0, one `Gemfile.lock` commit each. No other gem moved. Bundler Audit is clean.

## Evidence

- Seed 60392 replay on an export of the earlier `main` commit `4f730c5`: without the fix 1478 runs, 11 failures; with only `load_translations` 1478 runs, 0 failures (`seed-60392-replay`).
- `RAILS_ENV=test bundle exec puma -C config/puma.rb -b tcp://127.0.0.1:<free port>` with puma 7.2.5: `/` and `/admins/login` return 200, and `lsof` shows it listens on `127.0.0.1` only (`puma-serves`).
- `bin/rails runner` boots and loads bootsnap 1.27.1, puma 7.2.5 and `rdoc-8.2.0/lib/rdoc.rb` (through `sdoc`).
- `bundle exec bootsnap precompile --cache-dir <scratch> app/ lib/` exits 0 (`bootsnap-precompile`).

## Check results (all at `cf5e59b6`)

- `bin/rails test --seed 60392`: 1491 runs, 5110 assertions, 0 failures, 0 errors, 0 skips.
- `bin/rails test --seed 12345`: 1491 runs, 5110 assertions, 0 failures, 0 errors, 0 skips.
- `bin/rails test:importer`: 135 runs, 643 assertions, 0 failures, 0 errors, 0 skips.
- `bin/rails test:system`: 9 runs, 44 assertions, 0 failures, 0 errors, 0 skips.
- `bundle exec rubocop`: 1114 files inspected, no offenses.
- `bundle exec brakeman -q --no-pager`: no warnings.
- `bundle exec bundle-audit check --update`: no vulnerabilities (ruby-advisory-db `24f2693b`).

## Review outcome

- Round 1 (`b48d473e`): 2 nits, both fixed: "Name a single missing locale in the singular" and "Read the app locales from I18n::Config in the guard".
- Round 2 (`650b2b29`): no findings.
- Round 3 (`cf5e59b6`, the three gem updates and the widened plan): no findings.
- Reviewer: the Claude `reviewer` agent on Opus in a fresh pane. Codex: no.

## Limitations

- The Linux Docker image build did not run. It compiles the bootsnap 1.27.1 C extension and runs `bootsnap precompile` under `RAILS_ENV=production`.
- The production puma container on Linux was not run. Puma 7.2.5 was checked locally in the test environment and through the system tests.
