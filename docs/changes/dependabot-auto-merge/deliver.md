# Delivery: dependabot-auto-merge

## Delivered

- `.github/workflows/dependabot-auto-merge.yml` enables squash auto-merge on a Dependabot PR that updates one dependency by a minor or patch version.
- It skips major bumps, grouped and multi-dependency PRs, `github_actions` bumps and every non-Dependabot PR.
- A second commit bumps `nokogiri` 1.19.7 to 1.20.0 and `msgpack` 1.8.7 to 1.8.8 in `Gemfile.lock` only, because Bundler Audit failed on advisories already on `main`. Etienne chose this in a separate commit.
- The trigger is `pull_request` with no checkout. `dependabot/fetch-metadata` is pinned to `21025c70…` (v2.5.0). Write permissions sit on the job.

## Checks

- `bundler-audit`: no vulnerabilities after the bump. `brakeman`: no warnings. `rubocop`: no offenses. `bin/rails test`: 1491 runs, 0 failures, 0 errors, 0 skips.
- `yamllint` on the new file: pass. `actionlint` is not installed.
- Repository preflight (read-only): fork of `victorgonal/cityofbrass`, kept on Etienne's answer; `allow_auto_merge` true; `allow_squash_merge` false; `main` unprotected, no rulesets.
- No tests: the change is configuration.

## Review

- Round 1: five findings. One fixed (permissions moved to the job). Four dismissed with reasons: squash and protection follow after merge, the fork was kept by Etienne, and the missing post-merge CI run is a limitation.
- Round 2: no findings.
- Round 3 covers the lockfile bump.

## Limitations

- The workflow needs a real Dependabot PR to prove end to end.
- Squash merge, auto-merge and protection (Lint Ruby (RuboCop), Test, Check i18n) are applied by the coordinator after this PR merges, with Etienne's approval of the payload.
- Merges by `GITHUB_TOKEN` do not trigger the push-to-main CI run.
- `rails` and `ruby` are dependencies here and can auto-merge on a minor bump.
