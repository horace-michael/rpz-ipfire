# Changelog — rpz-ipfire (H-paks)

All functionality this changelog packages was designed and built by
[Jon Murphy](https://github.com/JonMurphy) — see
[docs/CHANGELOG_Jon_original.md](docs/CHANGELOG_Jon_original.md) for his
changelog exactly as he wrote it. This file tracks what is added on top of
his add-on: the packaging and, from 2.0.0, the Knot Resolver support.

Jon's changelog on its own: [docs/change-log.md](docs/change-log.md).

Version format: `{upstream_ver}H{pak_rev}` — e.g. `0.1.20H1` = upstream 0.1.20, paks rev 1.

---

## [2.0.0H1] - 2026-12-01

### Added
- One package for both resolvers. The installer detects the resolver and works
  with Unbound (Core Update 200 to 202) and with Knot Resolver (Core Update 206).
- Knot Resolver: the custom block list, the custom allow list and the external
  lists (for example Hagezi, abuse.ch, the DoH lists and the IPFire DBL lists)
  work as before. Lists are downloaded over HTTPS by the new `rpz-fetch`
  (hourly, or `rpz-fetch` by hand).
- The allow list always wins over any block, for the name it lists. Applying a
  change takes effect at once; the hourly download then removes the allowed
  names from the downloaded lists.
- `rpz-convert` imports the lists of an older installation. List names with an
  underscore get a hyphen (`BlockDOH_jpgpi250` becomes `BlockDOH-jpgpi250`).
- The web page text goes through the core translation engine on Core Update 206
  and through the add-on language tables on older cores, from one and the same page.

### Changed
- Allow and block lists on Knot Resolver are applied with `dnsctrl reload`; the
  web page restart button reloads the resolver.

### Fixed
- Unbound: the folder of the downloaded lists belongs to the user that writes it
  again after an update.
- The package files are owned by root. Update recommended.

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
- Package assets published with each release.
