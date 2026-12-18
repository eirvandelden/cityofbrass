# Glossary

- **Bump** — the next Version and its changelog notes, planned from the latest Version and the waiting Fragments.
- **Collection segment** — the second segment of a gallery attachment path, for example `faq_images` in `/attachments/gallery/faq_images/<id>/thumb`, which `Gallery::Image::ATTACHMENT_SEGMENTS` maps to one image type.
- **Dice mechanic** — the value of a dice-mechanic field: a dice expression such as `1d20+2d6`, or `Standard`, `Fate` or `Roll Under`, and nothing else around it.
- **Fragment** — one pull request's changelog entry, `changelog.d/<branch-slug>.md`, with a Level in its front matter and `### Added`, `### Changed`, `### Fixed` or `### Upgrading` sections.
- **GitHub release** — the object that `gh release create` makes on GitHub for a Version tag, holding that Version's notes. Avoid: release.
- **Image type** — the STI `type` value of a `Gallery::Image` row, for example `"Gallery::FaqImage"`.
- **Level** — `patch`, `minor` or `major`; the highest Level among the waiting Fragments picks the next Version.
- **Version** — a tagged `X.Y.Z` of the cityofbrass code, made by the release workflow on a merge to `main`; tags before 2.0.0 carry a `v` prefix. Avoid: release, when it means content, which is a Module or Published entity.
- **Version commit** — the commit `Version X.Y.Z` that the release workflow pushes to `main` together with its tag.
