# Changelog — rpz-ipfire (H-paks)

All functionality this changelog packages was designed and built by
[Jon Murphy](https://github.com/JonMurphy) — see
[docs/CHANGELOG_Jon_original.md](docs/CHANGELOG_Jon_original.md) for his
changelog exactly as he wrote it. This file tracks only the packaging
layer added on top of his add-on.

Jon's changelog on its own: [docs/change-log.md](docs/change-log.md).

Version format: `{upstream_ver}H{pak_rev}` — e.g. `0.1.20H1` = upstream 0.1.20, paks rev 1.

**Current GitHub status:** the `github` remote exists but is dormant by
design — this repo is almost entirely Jon Murphy's work, so no release is
pushed there until explicitly decided otherwise.

---

## [0.1.20H2] - 2026-09-08

### Fixed
- `rpz-metrics`: zone names containing underscore (`_`) were silently excluded
  from hit counting. The awk character class `[a-zA-Z0-9.-]` did not include `_`,
  so lists like `BlockDOH_jpgpi250` always reported 0 hits despite active blocks.
  Fixed by adding `_` to the class. Version bumped to v33.

---

## [0.1.20H1] - 2026-06-01

### Added
- Initial H-paks release based on upstream rpz-beta-0.1.20-20.
- Version format `{upstream_ver}H{pak_rev}` (e.g. `0.1.20H1`) introduced to track
  packaging revisions independently of Jon's upstream version.
- Package assets published on Codeberg.
