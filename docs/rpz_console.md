# Using the RPZ Console

All of the RPZ console commands on one page!

The add-on runs on IPFire with **Unbound** (Core Update 200 to 202) and with **Knot Resolver** (Core Update 206).
The same package installs on both and detects the resolver. Not every command exists on both; this table shows where:

| Command | Unbound (CU200 to CU202) | Knot Resolver (CU206) |
|---|---|---|
| [rpz-config](#create-a-config-file-for-rpz-via-rpz-config) | yes | yes |
| [rpz-make](#custom-allow-list-or-block-list-via-rpz-make) | yes | yes |
| [rpz-fetch](#download-the-lists-via-rpz-fetch-knot-resolver) | not needed, Unbound downloads the lists itself | yes (runs hourly) |
| [rpz-convert](#import-the-lists-of-an-older-installation-via-rpz-convert-knot-resolver) | not used | yes (runs at install and update) |
| [rpz-metrics](#metrics-of-rpz-usage-via-rpz-metrics) | yes | not available yet |
| [rpz-sleep](#pause-rpz-for-n-time-via-rpz-sleep) | yes | not available (needs `unbound-control`); the command says so and stops |
| [rpz-cache-clean](#remove-unused-cache-files-via-rpz-cache-clean-unbound) | yes (runs weekly) | not needed |


## Usage via Console/Terminal
To run this add-on, open the serial console, or open the local terminal, to access the IPFire box via SSH.  The scripts for set-up are listed in the table above.


## Create a config file for RPZ via "rpz-config"
The `rpz-config` script assists in creating or deleting RPZ files.

```bash
Usage: 	rpz-config  <action> <name> <url> <option>
		create or delete RPZ configuration files

Actions:
  add <name> <url>	adds new RPZ config file by RPZ name
  remove <name>		removes unneeded RPZ files by RPZ name
    <name>             unique alpha-numeric name for the RPZ file.  This name appears in the message log and
                         is the base file name for the config file. e.g., threatfox, urlhaus, PopUpAdsHZ
    <url>              URL for RPZ.  Must be in a format similar to https://example.com/path/filename.
                         Other protocols such as file://, ftp://, etc., will not work.
  reload            reloads configuration into the resolver (unbound or Knot Resolver)
  list              lists all active RPZ names and URLs

Option:
  --no-reload       do not reload the resolver at the end
```
<br>
Example commands:

```bash
rpz-config add MxLightHZ https://raw.githubusercontent.com/hagezi/dns-blocklists/main/rpz/light.txt

rpz-config remove MxLightHZ
```

<p align="center">
  <img width="900" src="images/rpz-config.png" alt="rpz-config" />
  <br />
  <small><em>example rpz-config command (Unbound output: it ends with <code>unbound-control reload</code>; on Knot Resolver the last step is <code>dnsctrl reload</code>)</em></small>
  <br />
</p>

On **Knot Resolver** `add` downloads the list at once (with `rpz-fetch`) and registers it; only `https://` URLs are
accepted. If the download fails, an empty list stays and the hourly run tries again.

## Custom allow list or block list via "rpz-make"
The `rpz-make` script loads the custom allow/block list into the resolver.

```bash
Usage:    rpz-make <name> <option>
            build the custom allow or block RPZ files
Name:
  allow       build RPZ file from allowlist
  block       build RPZ file from blocklist
  allowblock  build both RPZ files
  reload      reloads configuration into the resolver

Options:
  --no-reload   do not reload the resolver at the end
  --no-log      no log lines
```

Example commands:
```bash
rpz-make allow
rpz-make block
rpz-make allowblock
```

### Allow list
Sometimes outside RPZ lists will block a needed website.  Allowed items can be added to this list.

Edit the `/var/ipfire/dns/rpz/allowlist` and add the needed websites:

<p align="center">
  <img width="900" src="images/rpz_allow.png" alt="rpz_allow" />
  <br />
  <small><em>example allowlist</em></small>
  <br />
</p>

**The allow list always wins** over any block: over the downloaded lists and over your own block list, also under a
blocked top-level domain (block `*.us`, allow `zoom.us`: `zoom.us` is reachable). It applies to the name you list;
see note 4 about names that a lookup is redirected to (CNAME).

On **Knot Resolver** an entry becomes a line `name,allowed` in `/var/ipfire/dns/custom_domains`, and `name` and `*.name`
collapse into one line (the name and everything below it). Pressing **Apply** in the web page, or `rpz-make allow`,
makes it work at once: nothing waits for a download. The hourly `rpz-fetch` then removes the allowed names from the
downloaded lists, so that a line is only kept for names that a wider block (for example a blocked top-level domain)
still covers. The `rpz-metrics --allow-check` report (Unbound) shows which entries are still needed.

### Block list
The block list operates in a similar way as the allow list and is located at `/var/ipfire/dns/rpz/blocklist`.  A block
is active at once after **Apply** (or `rpz-make block`):

<p align="center">
  <img width="900" src="images/rpz_block.png" alt="rpz_block" />
  <br />
  <small><em>example blocklist</em></small>
  <br />
</p>

## Download the lists via "rpz-fetch" (Knot Resolver)
Knot Resolver cannot download a list itself, so the add-on does it. `rpz-fetch` runs every hour
(`/etc/fcron.hourly/rpz-fetch`); you can also run it by hand.

```bash
Usage:   rpz-fetch [-h] [-v] [-d] [-D] [--no-reload] [-n NAME -u URL]
  -h, --help       this help
  -v, --version    version
  -d, --debug      verbose steps
  -D, --dry-run    show what would be done, change nothing
  --no-reload      no dnsctrl reload
  -n, --name NAME  -u, --url URL   fetch only this one list (used by rpz-config add)
Without -n/-u: every enabled list in zonefiles.conf is registered and fetched. Knot Resolver only.
```

What it does for every enabled list: downloads it over HTTPS (only `https://`), keeps an untouched copy, writes the
live list without the rules of the names in your allow list, and swaps it in at once. A failed download keeps the
old list. The resolver is reloaded once, and only if a list changed. On Unbound the command does nothing, because
Unbound downloads its lists itself.

## Import the lists of an older installation via "rpz-convert" (Knot Resolver)
`rpz-convert` runs at install and update on Knot Resolver. It adds the lists found in
`/etc/unbound/local.d/*.rpz.conf` that are missing in `zonefiles.conf`, and never overwrites a line.

```bash
Usage:   rpz-convert [-h] [-v] [-d] [-D] [--root DIR]
  -h, --help     this help
  -v, --version  version
  -d, --debug    verbose steps
  -D, --dry-run  show what would be added, change nothing
  --root DIR     fake root directory (tests)
```

In the imported names an underscore becomes a hyphen (`BlockDOH_jpgpi250` becomes `BlockDOH-jpgpi250`).

## Metrics of RPZ usage via "rpz-metrics"
The `rpz-metrics` script searches the message logs for RPZ names and sorts the result (default sort is NAME).  Selecting all message logs (1 year or 53 message log files) may take ~60 seconds to complete. Unbound only; on Knot Resolver it says that the report is not available yet, because the Knot log does not name the list.

```bash
Usage: 	rpz-metrics <number of message logs> <option>
    default <number of message logs> is 2
    default <option> is sort by NAME

Option to sort:
  --by-name		sort the results by name

  --by-hits		sort the results by number of hits

  --by-lines	sort the results by number of lines in a RPZ list

  --active-all	include enabled lists and disabled list in results

Report:
  --allow-check	check every entry of the allow list (see below)
```

<p align="center">
  <img width="900" src="images/rpz_metrics.png" alt="rpz_metrics" />
  <br />
  <small><em>example metrics (Unbound only; on Knot Resolver the command prints a message and stops)</em></small>
  <br />
</p>

The table has one row per list that Unbound has loaded:

```
name                           hits       active  DNSBL    RPZ      lines  last download
----------------------------------------------------------------------------------------
doh.rpz.ipfire.org                5      enabled      *      -       8474     2026-12-01
HagheziMulti                     18      enabled      -      *     360310     2026-12-01
malware.rpz.ipfire.org            0      enabled      -      *     312962     2026-12-01
                          =========                             =========
Totals -->                       23                               681,746

DNSBL = list switched on in the IPFire DNS Firewall, RPZ = list of this add-on (rpz.cgi);  * yes, - no
```

* **DNSBL** is marked for the lists you switched on in the IPFire DNS Firewall page, **RPZ** for the lists of this
  add-on. A list that no client has asked for yet still gets a row (with 0 hits).
* **active** is `enabled`, or `empty` when the list is loaded but has no lines yet (its download has not arrived), or
  `disabled` (only with `--active-all`).
* A list configured in **both** places is loaded once by Unbound and only one of the two copies fills (the other
  stays empty). The report then adds a warning line with its name: remove it from one place.

### Is an allow entry still needed? "rpz-metrics --allow-check"
For every entry of `/var/ipfire/dns/rpz/allowlist` the report shows how often it was used (hits in the message logs),
which loaded lists (this add-on's lists, the DNS Firewall lists, the custom block list of the DNS Firewall) still have
a rule that could block that name, and a verdict:

```
allow entry               hits  covered by (loaded lists)          verdict
------------------------------------------------------------------------------------------
*.github.com                 4  HagheziMulti                       used
old-name.example.org         0  (none)                             ORPHAN: no loaded list blocks it
```

* **used**: the entry has hits and a list still has a rule for it.
* **idle**: a list still has a rule, but there were no hits in the logs that were read.
* **ORPHAN**: no loaded list has a rule for it any more, so there is nothing left to allow; you may delete it.

A rule `name` blocks that name only, `*.name` blocks the names below it only; an allow entry works the same way.
Run the report when Unbound has finished loading, because a list that is not loaded makes its entries look orphaned.
Only the message logs that are read (default 2) are counted for the hits.

### Pause RPZ for N time via "rpz-sleep"
Pause for NUMBER seconds. SUFFIX may be 's' for seconds, 'm' for minutes, 'h' for hours or 'd' for days.
**Unbound only.** The command uses `unbound-control`, which Knot Resolver does not have. On Knot it prints a message and stops (exit code 1) without changing anything.

```bash
Usage: 	rpz-sleep <sleep time>
    default <sleep time> is 5 minutes
```

<p align="center">
  <img width="900" src="images/rpz_sleep.png" alt="rpz_sleep.png" />
  <br />
  <small><em>example rpz_sleep command (Unbound only)</em></small>
  <br />
</p>

## Remove unused cache files via "rpz-cache-clean" (Unbound)
A list that you switch off in the IPFire DNS Firewall keeps its downloaded file in `/var/cache/unbound/` for good
(months of old files can add up to 150 MB and more). The file is only a cache: when the list is switched on again,
Unbound downloads it again. `rpz-cache-clean` removes such files; it runs weekly (`/etc/fcron.weekly/rpz-cache-clean`)
and you can run it by hand.

```bash
Usage:   rpz-cache-clean [-h] [-v] [-d] [-D] [-a DAYS]
  -h, --help       this help
  -v, --version    version
  -d, --debug      verbose steps
  -D, --dry-run    show what would be removed, remove nothing
  -a, --age DAYS   only files older than DAYS days (default 30, minimum 1)
```

It removes a file only if the list is not switched on in the DNS Firewall, the file is older than the age limit, and
the list is either not loaded by Unbound or is loaded from this add-on (then the cache file is not used). It removes
nothing when Unbound does not answer. The result is written to the system log (tag `rpz-cache-clean`); try
`rpz-cache-clean -D` first.

##  Logging
RPZ logging can be found in the unbound logs.  Go to **Logs** > **Systems Logs**, then click on **DNS: Unbound** in the drop-down, and then click the **Update** button.

<p align="center">
  <img width="900" src="images/system_log_unbound_rpz.png" alt="system_log_unbound_rpz" />
  <br />
  <small><em>example of RPZ in system logs</em></small>
  <br />
</p>

**Knot Resolver** writes one line per blocked lookup to `/var/log/messages`:
`[rules ] => local data applied, user: <client>, name: <name>.` It does not say which list blocked the name, and a
lookup that the allow list lets through is **not logged**.

### Notes
 1. Large RPZ files will slow down the unbound reload time and slow down a DNS lookup.  Over 500,000 lines of RPZ files (total lines for all RPZ files) is discouraged. Over 1,000,000 lines of RPZ files (total lines for all RPZ files) is NOT recommended.
    - the Hagezi Threat Intelligence Feed (largest size) is **NOT** recommended due to it's large size (lines = 1,354,431)
        - Hagezi TIF medium or TIF mini should be fine.
    - the Hagezi Gambling (largest size) is **NOT** recommended due to it's large size (lines = 937,035)
        - Hagezi Gambling medium or Gambling mini should be fine.
 2. Keep in mind there may be overlap between an RPZ list and a list offered in [IP Address Blocklists](https://www.ipfire.org/docs/configuration/firewall/ipblocklist).  Please review the lists chosen before activating.
 3. Unbound grows in memory with every reload that changes large lists (several hundred MB each in our tests with
    about 800,000 lines). On a box with little RAM check the Memory page after changing lists, and restart Unbound
    before the memory runs out.
 4. An allow entry applies to the name you list, not to the whole chain behind it. If a name is only an alias (CNAME)
    for another name, the other name is a new lookup. **Knot Resolver** applies your block rules to that other name
    too (a block of `*.cn` also blocks a name that is an alias into `.cn`); Unbound checks only the name that was
    asked. Allow the target name as well if you want it reachable.
 5. On **Knot Resolver** a name that needs a line in `/var/ipfire/dns/custom_domains` is looked up as plain DNS
    (UDP port 53), not through the DNS over TLS forwarder of the DNS settings page. DNSSEC is still checked for signed
    domains. The fewer names need a line, the less this applies: that is why the hourly `rpz-fetch` removes the
    allowed names from the downloaded lists and keeps a line only where a wider block covers the name.


[^1]: [https://unbound.docs.nlnetlabs.nl/en/latest/topics/filtering/rpz.html](https://unbound.docs.nlnetlabs.nl/en/latest/topics/filtering/rpz.html)
[^2]: [https://jpgpi250.github.io/piholemanual/doc/Unbound%20response%20policy%20zones.pdf](https://jpgpi250.github.io/piholemanual/doc/Unbound%20response%20policy%20zones.pdf)
