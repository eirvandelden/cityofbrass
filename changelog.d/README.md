# Changelog fragments

A pull request adds one file here, `changelog.d/<branch-slug>.md`, and never edits `CHANGELOG.md`. The release workflow reads every fragment on `main`, stamps the next version and deletes the fragments it used. A merge without a fragment still publishes a patch version, with a heading and no notes.

```markdown
---
level: minor
---

### Added
- **Name** — what an operator or player gets.
```

`level` is `patch`, `minor` or `major`:

- `major` when an operator must act on upgrade: a manual data step, a new or renamed setting or secret, a removed game system or URL.
- `minor` for a new capability.
- `patch` for a fix, a dependency bump and anything else.

A `major` fragment needs a numbered `### Upgrading` section; a lower level must not have one. A step may continue on lines indented by at least two spaces, such as a fenced snippet; blank lines inside the section are dropped, and any other line there is refused. Sections are `### Added`, `### Changed`, `### Fixed` and `### Upgrading`; each needs text, and an empty section is refused.

A fragment that does not read fails the pull request's CI and stops the release workflow until it is fixed.
