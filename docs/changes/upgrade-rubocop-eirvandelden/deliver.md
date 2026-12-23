# Delivery account: upgrade-rubocop-eirvandelden

Plan: `plan.md`, revision 2, accepted 2026-12-21 (`Delivery: autonomous`, `Codex: no`).

## Behaviour delivered

- `rubocop-eirvandelden` is locked at 1.0.0 (`66bb976d41258bb1bbafc407f4c06c2405e47645`, upstream `main` at lock time). A `#:` RBS inline signature above a `def` now passes this repository's RuboCop.
- Every public method, `attr_*` and `Data`/`Struct` member outside `test/` carries a `#:` signature or type: 927 method signatures and 24 attribute types. Types are `untyped` unless the code proves them; 44 methods prove `bool`, `String`, `String?`, `Rulebook?` or `Array[Rulebook]`.
- `CoreRules::Rulebook` and `Entitybuilder::Entity::MonsterBuildable::Value` subclass `Struct.new`/`Data.define` instead of the block form. Constants, members, `keyword_init: true` and method bodies are unchanged.
- Seven gems with security advisories are upgraded, one commit each: crass 1.0.10, addressable 2.10.0, action_text-trix 2.1.21, rack 3.2.9, jwt 3.3.2, omniauth 2.4.3 and image_processing 2.3.1. For image_processing the `Gemfile` constraint is now `~> 2.3`, `ruby-vips` is a direct dependency and `mini_magick` is removed. Etienne approved the major, the new line and the removal on 2026-12-21.
- New tests: `test/lib/core_rules/rulebook_test.rb` (predicates, keywords, license), `test/models/gallery/variant_formats_test.rb` (JPEG and GIF `:thumb`/`:medium` within limits) and `test/integration/activeplay_virtual_table_token_test.rb` (`new_token` decodes with the secret and HS256).

## Evidence

- Browser check (`image-variants`): headless Chrome uploaded a 600 × 450 JPEG, a 60 × 60 PNG and a 600 × 450 GIF to the gallery, and opened a rich-text message that holds the JPEG. It ran once with the pre-upgrade gems (image_processing 1.14.0) and once on the branch head (2.3.1). Both runs gave the same dimensions: JPEG and GIF thumbs 200 × 150, mediums 400 × 300, PNG 60 × 60, message preview 600 × 450. The mean pixel difference was 0.05 to 0.64 on a 0–255 scale, with no visible damage.
- Plan Proof diff checks: the `Gemfile` diff is exactly the three image_processing lines; the lock holds the recorded rubocop-eirvandelden SHA; `.rubocop.yml` and `.rubocop_todo.yml` are unchanged; no disable comment; the signature-only invariant filter prints nothing; the `attr_*` pair check exits 0; each gem commit's lock diff names only its gem.

## Check results (branch head 4316d92 code, recorded with delivery-evidence)

- `bundle exec rubocop --parallel`: 1112 files, no offenses.
- `bundle exec bundler-audit check --update`: No vulnerabilities found (advisory data of 2026-12-23).
- `bundle exec brakeman`: no warnings.
- `bin/rails test`: 1481 runs, 5084 assertions, 0 failures, 0 errors, 0 skips.
- `bin/rails test:system`: 9 runs, 44 assertions, 0 failures, 0 errors, 0 skips.

## Review outcome

- Round 1 (c99c68f): 2 Important, 2 Nit. Wrong `-> void` returns on helper methods and missing proven types were fixed in "Sign proven return types on predicates and helper methods". Back-to-back one-line defs were fixed in "Separate one-line defense methods in MonsterStats". The untracked `bin/ci` was dismissed: it predates this work and no commit holds it.
- Round 2 (852c2e0): no findings.
- Round 3 (4316d92, the gem upgrades and new tests): no findings.
- Plan critique: four rounds, every finding closed.

## Limitations

- image_processing 2 no longer sharpens after resize. Real photos may look slightly softer as gallery thumbnails and rich-text previews; the flat test fixtures show no visible difference.
- Order-dependent nl-locale test failures exist before this change: 11 failures with seed 60392, also on a commit that only adds a test. They go to a separate branch, `fix-locale-test-leak`. A CI run with an unlucky seed can go red on them.
- Only RuboCop parses the signatures; no Steep or `rbs_rails` checks them.
