# Changelog — rpz-ipfire (H-paks)

Tracks changes to the IPFire packaging layer on top of Jon Murphy's RPZ add-on.
Upstream changelog: [docs/change-log.md](docs/change-log.md)

Version format: `{upstream_ver}H{pak_rev}` — e.g. `0.1.20H1` = upstream 0.1.20, paks rev 1.

---

## [0.1.20H1] - 2026-06-01

### Added
- Initial H-paks release based on upstream rpz-beta-0.1.20-20.
- `H_PAK_REV` field introduced in `lfs/rpz` to track paks revision independently
  of upstream `VER` and `PAK_VER`.
- `scripts/make-package.sh` now auto-derives full version (`VER + H_PAK_REV`) from
  `lfs/rpz` — no hardcoded version fallback.
- `github` remote added; GitHub receives clean-history anchor commit + package assets only.
