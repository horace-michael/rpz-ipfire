# Upgrading from Unbound to Knot Resolver

How to keep your RPZ lists when you upgrade IPFire from Core Update 202 (or older) to
Core Update 203 or newer, where IPFire replaces the Unbound resolver with Knot Resolver.

> **Status: tested once on a real machine, from Core Update 200 to Core Update 206.** It worked
> after the steps below, but two problems with certain lists showed up on the way; they are
> described in [What happened on a real upgrade](#what-happened-on-a-real-upgrade-core-update-200-to-206)
> and [Known problems with some lists](#known-problems-with-some-lists). One test is not a
> guarantee: follow the checks below, keep the backup from step 1, and please report what you see.

## What changes in the upgrade

Unbound and Knot Resolver keep the RPZ lists in different places, and their configuration
files have a different structure. You cannot copy the Unbound files over: the add-on has to
build the Knot files itself.

| What | Unbound (Core Update 202 and older) | Knot Resolver (Core Update 203 and newer) |
|---|---|---|
| Downloaded lists | `/etc/unbound/zonefiles/<name>.rpz` | `/var/lib/knot-resolver/zones/<name>.zone` (plus the untouched download `<name>.raw`) |
| How a list is switched on | one file per list: `/etc/unbound/local.d/<name>.rpz.conf` | one line per list in IPFire's `/var/ipfire/dns/dnsbl` |
| Who downloads the lists | Unbound itself | the add-on: `rpz-fetch`, every hour (`/etc/fcron.hourly/rpz-fetch`) |
| Your allow list | `/etc/unbound/zonefiles/allow.rpz` | entries in IPFire's `/var/ipfire/dns/custom_domains` |
| Your block list | `/etc/unbound/zonefiles/block.rpz` | `/var/lib/knot-resolver/zones/block.zone` |
| The add-on's own settings | `/var/ipfire/dns/rpz/` | the same folder, unchanged |
| Lines the add-on added to IPFire files | not used | `/var/ipfire/dns/rpz/knot-owned` |

The folder `/var/ipfire/dns/rpz/` is the bridge between the two worlds. It holds:

- `zonefiles.conf`: your lists (name, on or off, URL), written by the web page on both resolvers;
- `allowlist` and `blocklist`: your own entries.

The add-on only ever changes the lines it added itself (they are recorded in `knot-owned`).
Lines you or IPFire put into `dnsbl` or `custom_domains` are never touched.

## What the add-on does on Knot Resolver

When the add-on is **installed or updated** on a Knot Resolver system, it runs these steps,
in this order:

1. `rpz-convert`: imports the lists found in `/etc/unbound/local.d/*.rpz.conf` that are
   missing in `zonefiles.conf`. It never overwrites a line. In the imported names an
   underscore becomes a hyphen (`BlockDOH_jpgpi250` becomes `BlockDOH-jpgpi250`).
2. `rpz-make allowblock --no-reload`: builds your block zone and your allow entries.
3. `rpz-fetch --no-reload`: registers every enabled list in `dnsbl` and downloads it.
4. `rpz-config reload`: reloads Knot Resolver.

**Important:** these steps run when the *add-on* is installed or updated, not when IPFire
itself is upgraded. After the core upgrade you must start them yourself, see step 4 below.

## The steps

### Step 1: before the upgrade, on Core Update 202

Make a backup of everything the add-on uses. The core upgrade may remove the Unbound files,
and `rpz-convert` needs `/etc/unbound/local.d/*.rpz.conf` to import from.

> **This backup is for Core Update 202 (Unbound) only.** It saves the Unbound files of the
> add-on so they can be converted once. From Core Update 203 on, Knot Resolver does not use
> these files any more: the add-on keeps its lists in `/var/lib/knot-resolver/zones/` and in
> `/var/ipfire/dns/dnsbl` instead, and builds them itself. Do not restore the Unbound files to
> make Knot Resolver use them; they are only the source for `rpz-convert` (step 4).

**Recommended: IPFire's own add-on backup.** In the web interface open **System, Backup**,
create a backup of the add-on **rpz** and download it to another computer. The add-on tells
IPFire what to save (the list `/var/ipfire/backup/addons/includes/rpz`):

```
/var/ipfire/dns/rpz/*                  your lists (zonefiles.conf), allow list, block list
/etc/unbound/zonefiles/allow.rpz       Unbound allow zone
/etc/unbound/zonefiles/block.rpz       Unbound block zone
/etc/unbound/local.d/*rpz.conf         one file per list: what rpz-convert imports from
```

The downloaded lists themselves are not in the backup; they are downloaded again after the
upgrade.

**Fallback: a copy by hand** from the console, if you cannot use the web backup:

```bash
tar -czf /root/rpz-before-upgrade.tar.gz \
    /var/ipfire/dns/rpz \
    /etc/unbound/local.d \
    /etc/unbound/zonefiles
echo "exit code: $?"
```

Write down what you have now, to compare later:

```bash
rpz-config list                        # your active lists
cat /var/ipfire/dns/rpz/zonefiles.conf # the same lists, as the web page stores them
ls /etc/unbound/local.d/*.rpz.conf     # one file per list
```

If you made the copy by hand, copy `/root/rpz-before-upgrade.tar.gz` to another computer as
well. The restore commands in step 3 use this file; with the web backup, restore the add-on
backup from **System, Backup** instead.

### Step 2: upgrade IPFire

Upgrade to Core Update 203 or newer the normal way. Reboot when IPFire asks for it.

### Step 3: check what survived

```bash
ls /etc/init.d/knot-resolver           # must exist: you are on Knot Resolver now
cat /var/ipfire/dns/rpz/zonefiles.conf # your lists must still be here
ls /etc/unbound/local.d/*.rpz.conf     # may or may not still exist
```

On the real upgrade from Core Update 200 to 206 the whole folder `/etc/unbound/` was gone,
so expect the last command to fail and restore the files as shown below.

If `zonefiles.conf` is missing or empty, restore the folder from the backup first:

```bash
tar -xzf /root/rpz-before-upgrade.tar.gz -C / var/ipfire/dns/rpz
echo "exit code: $?"
```

If `/etc/unbound/local.d/*.rpz.conf` is gone and some lists are missing in `zonefiles.conf`,
restore those files too, so `rpz-convert` can import them:

```bash
tar -xzf /root/rpz-before-upgrade.tar.gz -C / etc/unbound/local.d
echo "exit code: $?"
```

### Step 4: run the conversion

See first what `rpz-convert` would do. The dry run changes nothing:

```bash
rpz-convert -D -d
```

Each list it would import is shown as `add <name> (id <n>)`, followed by a total such as
`2 list(s) added (dry run)`. `0 list(s) added` is fine: it means every list is already in
`zonefiles.conf`.

Then do it, preferably by updating the add-on the same way you installed it (see the
[README](../README.md)), because the update runs all four steps from the section above.
If you cannot update the add-on, run the same steps by hand, in this order:

```bash
rpz-convert
rpz-make allowblock --no-reload
rpz-fetch --no-reload
rpz-config reload
echo "exit code: $?"
```

### Step 5: check the result

1. **The lists are known:**

   ```bash
   cat /var/ipfire/dns/rpz/zonefiles.conf   # imported lines end with "(imported by rpz-convert)"
   rpz-config list
   ```

   Compare with what you wrote down in step 1. Names with an underscore now have a hyphen.

2. **The lists are registered with IPFire:**

   ```bash
   cat /var/ipfire/dns/dnsbl
   cat /var/ipfire/dns/rpz/knot-owned        # one "dnsbl:<name>" line per list
   ```

3. **The lists were downloaded:**

   ```bash
   ls -l /var/lib/knot-resolver/zones/
   ```

   Each enabled list has a `<name>.zone` file that is not empty. Your own block list is
   `block.zone`.

4. **The add-on's messages:** every step writes to the system log.

   ```bash
   grep -E "rpz-convert|rpz-fetch|rpz-make|rpz-config" /var/log/messages | tail -n 40
   ```

   Look for `rpz-fetch: N updated, 0 failed`. A line with `error:` names the list that failed,
   for example a download that did not work (the old file is then kept).

   Also check that Knot Resolver accepted the lists. This must print nothing:

   ```bash
   grep -E "error parsing zone file|Reloading of the configuration file failed" /var/log/messages | tail -n 5
   ```

   If it prints lines, no list is loaded at all: see
   [Known problems with some lists](#known-problems-with-some-lists).

5. **Blocking works:** look up a name that one of your lists blocks, from a computer in your
   network. It must not resolve. Then look up a name on your allow list: it must resolve.
   On Knot Resolver every blocked lookup appears in `/var/log/messages` as
   `[rules ] => local data applied`.

6. **The web page:** open the RPZ page in the IPFire web interface. Your lists, your allow
   list and your block list must show as before.

## What is different after the upgrade

- `rpz-metrics` and `rpz-sleep` work on Unbound only; on Knot Resolver they print a message
  and stop. See the [console guide](rpz_console.md).
- The lists are downloaded every hour by `rpz-fetch`, not by the resolver.
- The old Unbound files in `/etc/unbound/` are no longer used. Keep the backup from step 1
  until you are sure everything works.

## What happened on a real upgrade (Core Update 200 to 206)

The steps above were run once on a real machine that used Unbound. It was upgraded from
Core Update 200 to 206 in one run: Pakfire applied all the core steps in between one after
the other, then the machine was rebooted. What we saw:

- **No core step failed.** DNS switched from Unbound to Knot Resolver during the run and
  kept answering.
- **`/etc/unbound/` was removed completely:** the `.rpz.conf` files, the downloaded zone
  files and the Unbound configuration. Only `/var/ipfire/dns/rpz/` (your lists, allow list
  and block list) was left untouched.
- **Blocking was off from the switch to Knot Resolver until the add-on was updated.** `/var/ipfire/dns/dnsbl`
  had no RPZ list, so no list was active. DNS itself worked all the time.
- **Restore and update worked as in this guide.** We restored `/etc/unbound/local.d` from an
  add-on backup that was made while the machine still ran Unbound (step 3), then updated the
  add-on (step 4). `rpz-convert` imported the 4 lists that existed only as `.rpz.conf` files;
  the other lists were already in `zonefiles.conf`. All 14 lists were then registered.
- **Then two kinds of list problem showed up** (next section). After the unusable lists were
  switched off in the RPZ page, a full `rpz-fetch` ended with `0 failed`, the reload went
  through, and names from the lists returned `NXDOMAIN`.
- **Memory use went down.** The same machine showed far less memory in use after the upgrade
  (about 13% of its RAM, from 35 to 40% before). We did not measure the cause; it could be
  the change of resolver, fewer active lists, or the reboot.

## Known problems with some lists

### One list with Windows line endings stops all lists from loading

Some list providers send their file with Windows line endings (a hidden `^M`, also called
CR, at the end of every line). Knot Resolver refuses such a file. The reload then fails for
**every** list, not only for that one, and Knot Resolver keeps its old settings. The add-on
does not protect against this in version 2.0.0H3. Versions after 2.0.0H3 remove the CR bytes
when they build the live zone, so this section is then only needed for the older version.

We saw it with the abuse.ch SSLBL zone. Symptoms:

- `rpz-fetch` says `updated` for the list, but the reload fails.
- No blocked lookup appears in `/var/log/messages` (no `local data applied` lines), and
  names from your lists resolve normally.
- The log has lines like these:

  ```
  [rules ] error parsing zone file `/var/lib/knot-resolver/zones/<name>.zone`:1, error -996: unsupported CRLF newline, remove CR bytes
  Reloading of the configuration file failed ... Configuration has NOT been changed.
  ```

Find the file, and fix it for the moment:

```bash
grep -l $'\r' /var/lib/knot-resolver/zones/*.zone           # which zone has the CR bytes
sed -i 's/\r$//' /var/lib/knot-resolver/zones/<name>.zone   # remove them (keep a copy first)
rpz-config reload
echo "exit code: $?"
```

This fix lasts only until the next hourly download, which brings the CR bytes back. The
lasting fix is to switch the list off on the RPZ page of the web interface, or to take it
from a source that sends Unix line endings.

### Lists that no longer exist

On 15 December 2026 the download addresses of the abuse.ch ThreatFox list
(`threatfox.abuse.ch/downloads/threatfox.rpz`) and of the abuse.ch URLhaus list
(`urlhaus.abuse.ch/downloads/rpz/`) answered `HTTP 410 (Gone)`. `rpz-fetch` then reports
`download of "<name>" failed`, and the list does nothing. This does not depend on the
resolver: it would fail on Unbound in the same way. Switch such a list off on the RPZ page;
the next `rpz-fetch` then no longer tries it and takes it out of IPFire's `dnsbl` list.

### A list name that IPFire already uses

On Knot Resolver IPFire has its own list `/var/ipfire/dns/dnsbl` with its own DBL lists, named
like `malware.rpz.ipfire.org`. If one of your add-on lists has the same name, the add-on
does not touch that line, because it did not write it. We saw this on a second real machine
after the upgrade, with the add-on list `malware.rpz.ipfire.org`:

```
rpz-fetch: error: rpz: "malware.rpz.ipfire.org" already exists in dnsbl and is not ours.
rpz-fetch: info: rpz-fetch: 6 updated, 1 failed
```

The other lists load normally. The one with the clash is not loaded by the add-on, and
`rpz-fetch` ends with exit code 1 every hour, which is why it counts as one failure. On the
first machine the same list registered without a problem, because IPFire's list was still
empty there. If you meet this, switch the add-on's copy off on the RPZ page and use the
IPFire list of that name instead (IPFire's own DNS settings). That it is the same list is
likely, since both come from `dbl.ipfire.org`; we did not compare the two.

Versions after 2.0.0H3 skip such a list with a `warning:` line and do not count it as a failure, so
`rpz-fetch` ends with exit code 0 and the other lists are not held up.

## If something goes wrong

- Keep the backup from step 1 (the add-on backup or `/root/rpz-before-upgrade.tar.gz`); it
  holds your lists and your own entries.
- Every step above can be run again: `rpz-convert` never adds a list twice, and `rpz-fetch`
  only changes the lines the add-on added itself.
- Please report it, with the output of step 5 (point 4), on the forum or as a GitHub issue.
