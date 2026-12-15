# Response Policy Zones (RPZ)

> **Credit where it's due.** This add-on was designed and built by
> [Jon Murphy](https://github.com/JonMurphy), who shipped a working RPZ
> integration for IPFire roughly a year and a half before the IPFire
> project built one of its own. His add-on has protected many IPFire instances and networks for
> over a year and, as of this writing, is still in use on many systems,
> blocking telemetry, phishing, and malware/C&C traffic. This repo is
> a fork that packages and extends his work — see [`README_Jon_original.md`](README_Jon_original.md)
> for his README exactly as he wrote it, and Jon's own words in
> [Appreciations](#appreciations) below.

## One add-on for every IPFire: Unbound or Knot

Whatever your IPFire runs underneath, the RPZ add-on works for you, with the same package, the same web page and the same allow and block lists:

| Your IPFire | Its DNS resolver | RPZ add-on |
|---|---|---|
| Core Update 200 to 202 | Unbound | works (tested on 202) |
| Core Update 203 and later | Knot Resolver | works (tested on 206) |

The installer detects the resolver and adapts, so you never choose a version. Upgrade IPFire from the Unbound world to the Knot world later, and the add-on comes with you: it imports the lists of the older installation.

The RPZ Add-on enhances IPFire’s built-in DNS resolver (Unbound up to Core Update 202, Knot Resolver from Core Update 203) by integrating Response Policy Zone (RPZ) functionality. RPZ is a standardized mechanism for defining local DNS policies and loading them from external sources. This approach is similar to standalone tools like Pi-hole but is integrated into IPFire, eliminating the need for a separate device on the network.

In practice, this means admins can easily block access to harmful sites — phishing pages, malware servers, ad networks, and similar threats — by intercepting DNS lookups before a connection is attempted. Since malicious domain names tend to change far less frequently than the IP addresses behind them, DNS-level blocking is an efficient and low-maintenance first line of defense. 

It's worth noting that RPZ only blocks the domain name lookup; if a user connects directly via IP address, RPZ will not intervene. For IP-based blocking, [IP Address Blocklists](https://www.ipfire.org/docs/configuration/firewall/ipblocklist) are the appropriate companion tool.

Another companion is the [firewall-local](https://github.com/horace-michael/firewall-local) add-on, which goes further on the IP side:
 - **ASN blocking**, in both directions: stop a hostile network from probing you, and stop your own LAN hosts from calling home to it.
 - **Company Block**: name a company and the add-on resolves it to all of its networks, which rotate across many ASNs and thousands of ranges, so you do not have to maintain them by hand.
 - **Country allow-list mode**: the default is to drop everything, and you add only the few countries you trust (IPFire's native country block works the other way round).

The [feature list of firewall-local](https://github.com/horace-michael/firewall-local/blob/master/docs/FEATURE_LIST.md) explains each case with the situation it solves.

Under the hood the add-on adapts to the resolver, and a set of scripts handles configuration, the RPZ sources and metrics:
 - **Unbound** (Core Update 200 to 202): the add-on inserts roughly ten lines into Unbound's configuration (per list). The external RPZ lists are downloaded by Unbound itself and the add-on's scripts are responsible only for configuration and setup.
 - **Knot Resolver** (Core Update 203 and later): Knot cannot download a list itself, so the add-on downloads the lists over HTTPS every hour and hands them to IPFire's own list loader. Your allow list becomes entries in the resolver's allow file, and a change takes effect at once. See [Using the RPZ Console](docs/rpz_console.md) for the commands and for what differs between the two.

A local allowlist and blocklist are also included — the allowlist lets admins exempt legitimate sites that may be incorrectly flagged and need to stay accessible. The blocklist allows for custom blocking rules on top of the external RPZ sources.


**Moving from Core Update 202 or earlier to 203 or later?** Read [Upgrading from Unbound to Knot](docs/upgrade_unbound_to_knot.md) first.

## Installation
The add-on is a Pakfire package (`rpz-ipfire-v<version>.ipfire`) that you install by hand. It works on Unbound
(Core Update 200 and 202) and on Knot Resolver (Core Update 206); the installer detects the resolver by itself.
Run these commands on the IPFire box as `root`. Step 3 asks GitHub for the newest stable release (a prerelease
is never "latest"); to install another one, set `VER` by hand there, for example `VER=v2.0.0H3`:

```bash
# 1 - go to the Pakfire work directory (never /tmp) and remove leftovers of earlier packages:
cd /opt/pakfire/tmp/
rm -f install.sh update.sh uninstall.sh ROOTFILES files.tar.xz

# 2 - the GitHub API of this repository:
API="https://api.github.com/repos/horace-michael/rpz-ipfire"

# 3 - the newest stable release:
VER=$(curl -s "${API}/releases/latest" | sed 's/,/\n/g' | grep '"tag_name":' | head -n 1 | sed -E 's/.*"([^"]+)".*/\1/')
echo "Installing ${VER}"

# 4 - download the package and its checksum (through the asset ids of that release):
ASSETS=$(curl -s "${API}/releases/tags/${VER}")
for FILE in "rpz-ipfire-${VER}.ipfire" "rpz-ipfire-${VER}.ipfire.sha256" ; do
  ID=$(echo "${ASSETS}" | grep -C 5 "name\": \"${FILE}\"" | grep '"id":' | head -n 1 | awk '{print $2}' | sed 's/,//')
  curl -sL -H "Accept: application/octet-stream" "${API}/releases/assets/${ID}" -o "${FILE}"
done

# 5 - verify the checksum (the output must say: OK):
sha256sum --check "rpz-ipfire-${VER}.ipfire.sha256"

# 6 - unpack the package:
tar --verbose --extract --file="rpz-ipfire-${VER}.ipfire"

# 7 - check that there are five (5) new files: install.sh, update.sh, uninstall.sh, ROOTFILES, files.tar.xz
ls -l /opt/pakfire/tmp

# 8 - install the add-on:
NAME=rpz ./install.sh
# -or- to update an installed version (your lists and settings are kept):
#      NAME=rpz ./update.sh
# -or- to remove it:
#      NAME=rpz ./uninstall.sh
```

The installer registers the file list (`ROOTFILES`) itself, so no manual copy is needed. After the install,
open the entry **Response Policy Zones (RPZ)** in the IPFire menu of the web interface.


## Usage
To open the RPZ WebGUI, go to menu **IPFire** > **Response Policy Zones (RPZ)**:

<p align="center">
  <img width="700" alt="rpz_webgui_menu" src="docs/images/rpz_webgui_menu.png" />
</p>


## Zonefiles section
View a list of RPZ Names, URLs, and a short Remark for each zonefile item. Too many RPZ lists will slow down the DNS resolver (measured on Unbound).

### Add
To add a new RPZ list, click the **Add** button in the lower right corner of the Zonefiles section.

<p align="center">
  <img width="780" src="docs/images/rpz_add.png" alt="rpz_add" />
  <br />
  <small><em>click Add</em></small>
  <br />
</p>

Add a Name and the URL of a RPZ list.  A small remark can also be added.  Then click **Save**.

<p align="center">
  <img width="800" src="docs/images/rpz_edit_zonefiles_entry.png" alt="rpz_edit_zonefiles_entry" />
  <br />
  <small><em>example Edit window</em></small>
</p>

Multiple adds or edits can be done at one time before clicking **Apply**.

**Note**: Remember to press **Apply** after you have finished your modifications.  The **Apply** reloads the DNS resolver (`unbound-control reload` on Unbound, `dnsctrl reload` on Knot Resolver), which loads the various RPZ configuration files.

<p align="center">
  <img width="780" src="docs/images/rpz_apply.png" alt="rpz_apply" />
  <br />
  <small><em>Do not forget to click Apply</em></small>
</p>

### Edit
To edit an existing line, click on the pencil.

<p align="center">
  <img width="780" src="docs/images/rpz_zonefile_item.png" alt="rpz_zonefile_item" />
  <br />
  <small><em>click on pencil</em></small>
</p>

Make the needed changes and then click **Save**.

<p align="center">
  <img width="800" src="docs/images/rpz_edit_zonefiles_entry.png" alt="rpz_edit_zonefiles_entry" />
  <br />
  <small><em>click on Save after edit</em></small>
</p>

Multiple adds or edits can be done at one time (before clicking **Apply**).

**Note**: Remember to press **Apply** after you have finished your modifications. The **Apply** reloads the DNS resolver (`unbound-control reload` on Unbound, `dnsctrl reload` on Knot Resolver), which loads the various RPZ configuration files.

<p align="center">
  <img width="780" src="docs/images/rpz_apply.png" alt="rpz_apply" />
  <br />
  <small><em>Do not forget to click Apply</em></small>
</p>


## Custom lists section
List of allowlist domains and blocklist domains.  Clicking apply loads the custom allowlist and blocklist into the resolver's RPZ (Unbound or Knot Resolver). The allowlist always wins over any block for the names it lists, and a change takes effect at once.

<p align="center">
  <img width="800" src="docs/images/rpz_custom_lists.png" alt="rpz_custom_lists" />
  <br />
  <small><em>example custom lists</em></small>
</p>


Domains are entered in this format:

```bash
domain.com
subdomain.domain.com

# to include all subdomains within a domain, add the "*" to the start of the line
*.domain.com
*.subdomain.domain.com
```

**Note**: the asterisk `*` is only allowed as the first character in the line.   It represents all subdomains within a given domain.

### Allowlist
At times an outside RPZ list will block a needed website. Allowed domains can be added to this list and thus unblock that domain.

### Blocklist
The block list operates in a similar way to the allowlist. After making changes to the custom allow/block lists, click **Save**.

<p align="center">
  <img width="800" src="docs/images/rpz_custom_save2.png" alt="rpz_custom_save" />
  <br />
  <small><em>click on Save after changes</em></small>
</p>

Multiple adds or edits can be done at one time (before clicking **Apply**).

**Note**: Remember to press **Apply** after you have finished your modifications.

<p align="center">
  <img width="800" src="docs/images/rpz_custom_apply2.png" alt="rpz_custom_apply" />
  <br />
  <small><em>click on Apply</em></small>
</p>

## Logging
**Unbound** (Core Update 200 to 202): RPZ logging can be found within the unbound logs.  Go to **Logs** > **Systems Logs**, click on **DNS: Unbound** in the drop-down, and then click the **Update** button.

<p align="center">
  <img width="800" src="docs/images/system_log_unbound_rpz.png" alt="system_log_unbound_rpz" />
  <br />
  <small><em>example of RPZ in system logs</em></small>
</p>

**Knot Resolver** (Core Update 203 and later): every blocked lookup is written to `/var/log/messages` as `[rules ] => local data applied, user: <client>, name: <name>.` The line does not name the list, and a lookup that the allowlist lets through is not logged. The `rpz-metrics` report is available on Unbound only for now (see [Using the RPZ Console](docs/rpz_console.md)).


### Notes
 1. Large RPZ files will slow down the resolver's reload time and slow down a DNS lookup (measured on Unbound).  Over 500,000 lines of RPZ files (total lines for all RPZ files) is discouraged. Over 1,000,000 lines of RPZ files (total lines for all RPZ files) is NOT recommended.
    - the Hagezi Threat Intelligence Feed (largest size) is **NOT** recommended due to its large size (lines = 1,354,431)
        - Hagezi TIF medium or TIF mini should be fine.
    - the Hagezi Gambling (largest size) is **NOT** recommended due to its large size (lines = 937,035)
        - Hagezi Gambling medium or Gambling mini should be fine.

 2. Keep in mind there may be overlap between an RPZ list and a list offered in [IP Address Blocklists](https://www.ipfire.org/docs/configuration/firewall/ipblocklist).  Please review the lists chosen before activating.

 3. **Knot Resolver (Core Update 203 and later):** a list file with Windows line endings (a hidden `^M` at the end of each line) makes the reload fail for **all** lists, and no list is loaded. We saw this with the abuse.ch SSLBL zone. Versions after 2.0.0H3 remove the CR bytes themselves. See [Known problems with some lists](docs/upgrade_unbound_to_knot.md#known-problems-with-some-lists) for how to find the file and what to do. After you add a list, check that `grep "error parsing zone file" /var/log/messages` prints nothing.


## Recommended RPZ lists
 1. [Hagezi - DNS Blocklists](https://github.com/hagezi/dns-blocklists?tab=readme-ov-file#zap-dns-blocklists---for-a-better-internet)
 2. [ThreatFox - DNS Response Policy Zone (RPZ)](https://threatfox.abuse.ch/export/#rpz) - **not usable at the moment:** its download address answered `HTTP 410 (Gone)` on 15 December 2026, so `rpz-fetch` cannot get the list. Check the abuse.ch page before you switch it on.
 3. [URLHaus - DNS Response Policy Zone (RPZ)](https://urlhaus.abuse.ch/api/#rpz) - **not usable at the moment:** same answer (`HTTP 410 (Gone)`) on 15 December 2026.
 4. [jpgpi250 - DNS block list for DoH](https://github.com/jpgpi250/piholemanual)


## RPZ console commands
See the RPZ console commands here --> [Using the RPZ Console](docs/rpz_console.md)

| Command | Unbound (Core Update 200 to 202) | Knot Resolver (Core Update 203 and later) |
|---|---|---|
| `rpz-config`, `rpz-make` | yes | yes |
| `rpz-metrics` | yes | **no: Unbound only.** Knot does not log the list name of a hit; the command says so and stops. |
| `rpz-sleep` | yes | **no: Unbound only.** It needs `unbound-control`, which Knot does not have; the command says so and stops. |

The screenshots of `rpz-config` and `rpz-sleep` in the console guide show Unbound output (`unbound-control reload`); on Knot `rpz-config` ends with `dnsctrl reload` instead.


## Links
 * [dnsrpz.info - DNS Response Policy Zones](https://dnsrpz.info)
 * [Wikipedia - Response policy zone](https://en.wikipedia.org/wiki/Response_policy_zone)
 * [unbound - Response Policy Zones](https://unbound.docs.nlnetlabs.nl/en/latest/topics/filtering/rpz.html)
 * [Knot Resolver - policy module](https://knot-resolver.readthedocs.io/en/stable/modules-policy.html)

#### Appreciations

This effort, which began in mid-2023, involves numerous volunteers who have generously offered their guidance, time spent developing new code, time spent testing, and their overall and much appreciated support.  This is what a Community effort is all about!

 - A thank you to [Peter Russell @ jpgpi250](https://github.com/jpgpi250/piholemanual)  for his work, his PDF documents, and his time answering my newbie questions around RPZ.  His work is the inspiration for this project.

 - A thank you to Bernhard Bitsch @ bbitsch for his suggestions, BIG help with rpz-metrics, testing of the first versions (with detailed bug reports!), and kind words when I was down.

 - A thank you to Leo Hofmann @ luani for his coding efforts around the RPZ WebGUI (rpz.cgi).  I wish I could code like that!

 - And an extra big "Thank you!" to the many volunteer testers.

PS - There were many excellent options, enhancements, and additional functionality that were suggested along the way.  My apologies for not getting those implemented.

[^1]: [https://unbound.docs.nlnetlabs.nl/en/latest/topics/filtering/rpz.html](https://unbound.docs.nlnetlabs.nl/en/latest/topics/filtering/rpz.html)
