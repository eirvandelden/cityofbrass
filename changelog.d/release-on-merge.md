---
level: major
---

### Added
- **Versions** — every merge to `main` now publishes a version `X.Y.Z`: a git tag, a GitHub release with notes, a dated entry in `CHANGELOG.md` and `CityOfBrass::VERSION`.
- **Changelog fragments** — a pull request states its level and notes in one file in `changelog.d/`.

### Fixed
- **Security updates** — rack 3.2.9, addressable 2.10.0, crass 1.0.10 and image_processing 2.3.1 close the advisories bundler-audit reported, two of them critical.

### Changed
- **Image thumbnails** — image_processing 2 no longer sharpens after a resize, so gallery thumbnails are slightly softer, and it refuses image formats whose vips loaders are not fuzz-tested.

### Upgrading
1. Tags drop the `v` prefix from 2.0.0 on. The old tags `v1.7.0` and `v1.7.1` stay.
2. Read the version of the code from `CityOfBrass::VERSION` or from the tag.
3. Add a changelog fragment to every pull request, as `changelog.d/README.md` describes.
