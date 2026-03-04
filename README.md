# RPZ Add-on for IPFire

## Overview
This is a Response Policy Zone (RPZ) add-on for IPFire, originally created by **Jon Murphy**. The project aims to provide an additional layer of protection by filtering DNS requests directly at the gateway level. 

The primary goal is to protect users from "internet trash," including scammers and hostile sites, by heading off trouble on the front end.

## Vision & Philosophy
* **Centralized Protection**: Ability to manage security in one place for the entire network.
* **Community Driven**: Built on proposals and verification from the IPFire community.
* **Open Source Spirit**: Distributed under **The Unlicense**, dedicated to the public domain.
* **Performance**: Utilizes Unbound's native RPZ capabilities for fast filtering and efficient updates.

## Features
- **WebGUI**: Integration with IPFire's WUI (thanks to Leo Hofmann) for easy management of blocklists and allowlists.
- **Custom Lists**: Support for local `allowlist` and `blocklist` entries.
- **Automated Updates**: External lists are updated "automagically" by Unbound via the SOA mechanism.
- **Validation**: Built-in regex validation for domain entries to prevent DNS configuration errors.
- **Metrics**: Integrated `rpz-metrics` for monitoring filtering activity.

## Credits
- **Original Author**: Jon Murphy
- **Inspiration**: Based on the DNS sinkhole work by Peter Russell (jpgpi250).
- **Contributors**: see original IPFire community topic for additional details

## Disclaimer
v1.18 is a **test version** (Beta). It was created to gather feedback and improve IPFire's DNS filtering capabilities. Use with caution in production environments.

---
*Source: [IPFire Community Forum](https://community.ipfire.org/t/i-created-a-test-version-of-a-rpz-add-on-and-i-am-looking-for-feedback/11934)*
