# Changelog — rpz-ipfire (H-paks)

All functionality this changelog packages was designed and built by
[Jon Murphy](https://github.com/JonMurphy) — see
[docs/CHANGELOG_Jon_original.md](docs/CHANGELOG_Jon_original.md) for his
changelog exactly as he wrote it. This file tracks what is added on top of
his add-on: the packaging and, from 2.0.0, the Knot Resolver support.

Version format: `{upstream_ver}H{pak_rev}` — e.g. `0.1.20H1` = upstream 0.1.20, paks rev 1.

---

## [2.0.0H5] - 2026-12-20

### Added
- The package release number is now recorded on the box: `rpz-functions` gets `release="<version>"` at build time, taken from `lfs/rpz`.

## [2.0.0H4] - 2026-12-15

### Fixed
- Knot Resolver: a list downloaded with Windows line endings (CRLF) no longer stops the reload for all lists. The live zone is built without the CR bytes; the raw download stays as it came.
- Knot Resolver: a list whose name already exists in IPFire's own `dnsbl` is skipped with a `warning:` line and no longer counts as a failure, so the hourly `rpz-fetch` ends with exit code 0.

### Documentation
- The README links the guide [Upgrading from Unbound to Knot](docs/upgrade_unbound_to_knot.md).
- The guide now reports a real upgrade from Core Update 200 to 206 and two known problems with some lists: a list with Windows line endings stops the reload for all lists on Knot Resolver, and the abuse.ch ThreatFox and URLhaus downloads answered `HTTP 410 (Gone)` on 15 December 2026. The README marks both abuse.ch lists as not usable at the moment.

---

## [2.0.0H3] - 2026-12-10

### Added
- German, Italian and Romanian translations of the web page and menu entry (Core Update 206 and newer).

---

## [2.0.0H2] - 2026-12-02

### Added
- `rpz-metrics` (Unbound): the report now also lists the lists of the IPFire DNS Firewall, with two columns, `DNSBL`
  and `RPZ`, that show where each list is switched on. A list that nobody has asked for yet still gets a row.
- `rpz-metrics --allow-check` (Unbound): checks every entry of the allow list. It shows how often the entry was used,
  which loaded lists still have a rule for it, and whether it is still needed (`used`, `idle`) or has nothing left to
  allow (`ORPHAN`).
- `rpz-cache-clean` (Unbound) and a weekly job: removes the cached files of IPFire DNS Firewall lists that are switched
  off and old, which can free a lot of disk space.
- The console documentation (`docs/rpz_console.md`) covers all commands, the differences between Unbound and Knot
  Resolver, and the allow list rules.

### Changed
- `rpz-metrics`: a list that is loaded but has no lines yet (its first download has not arrived) is shown as `empty`
  and no longer disappears from the report. A list that is configured both in the DNS Firewall and in this add-on is
  reported with a warning.
- Removed the duplicate copy of Jon Murphy's changelog (`docs/change-log.md`); the preserved original is
  `docs/CHANGELOG_Jon_original.md`.
- `rpz-sleep` (Unbound only): on Knot Resolver it now stops with a clear message instead of failing, because Knot cannot
  pause its lists.
- README: describes Unbound and Knot Resolver side by side and marks the commands that work on Unbound only
  (`rpz-metrics`, `rpz-sleep`); `rpz-config` and `rpz-make` work on both. The screenshots were taken again.

### Fixed
- Core Update 206: the add-on's menu entry showed an empty label.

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
