# eufy-sdk (patched)

> **Retired (5 December 2026).** The official [ha-eufy-sdk](https://github.com/mega-yfue/ha-eufy-sdk) 0.8.0 fixes
> this upstream: the Connectivity sensor follows the device's liveness facts. Install the official integration
> instead; to switch, follow "To go back" below. This repository is archived.

The official [ha-eufy-sdk](https://github.com/mega-yfue/ha-eufy-sdk) Home Assistant integration plus one
fix: **the Connectivity sensor follows the same liveness facts as the device's availability**.

In 0.7.0 the Connectivity (Online) sensor reads the cloud's `deviceStatus` flag directly. The integration
itself no longer trusts that flag for availability: it judges a device offline from the bridge's liveness
facts (`availability`, `streaming`, `p2pReachable`, `lastSeenMs`). An Indoor Cam (T8W11C) reports
`deviceStatus: false` while it streams and works, so its Connectivity sensor reads `off` permanently while
every other entity of the camera is available. Automations that use the sensor to tell "the camera is
offline" from "the bridge lost the camera" get the wrong answer. The patch makes the sensor use the same
`device_offline()` check, falling back to `deviceStatus` only for a device that reports no liveness facts.

This is a stopgap, and this repository goes away once an official release fixes it.

## Install

Home Assistant's marketplace (HACS-compatible) won't let two repositories own `eufy_sdk`. It won't install this one
while the official one is installed, and it won't uninstall the official one while its config entry exists.
Deleting the config entry would recreate every entity with new IDs, so switch the marketplace over instead.
The files and the config entry stay as they are:

1. Snapshot Home Assistant, then stop it (`ha core stop`).
2. In `/config/.storage/marketplace.repositories`, find `mega-yfue/ha-eufy-sdk` and set `installed` to `false`,
   and `installed_commit` and `version_installed` to `null` (back the file up first).
3. Start Home Assistant. In the marketplace, add `https://github.com/Danebrouwer97/ha-eufy-sdk-patched` as a custom
   repository (category integration), install **eufy-sdk (patched)**, and remove the official repository.
4. Restart Home Assistant. The integration shows as version `<official>+patched.1`, and its update entity is
   `update.eufy_sdk_patched`. Remove the official repository's orphaned `update.eufy_sdk` and
   `switch.eufy_sdk_pre_release` entities.

To go back, do the same the other way round: mark this repository as not installed, then add and install the
official one.

## Layout

| Path | What it is |
|---|---|
| `custom_components/eufy_sdk/` | The official release named in `UPSTREAM_VERSION`, with the patch applied and the manifest version marked `+patched.1`. |
| `patches/0001-connectivity-follows-liveness.patch` | The change, tests included. |
| `scripts/check-upstream.sh` | Checks for a new official release, applies the patch to it and runs the integration's tests. |
| `.github/workflows/check-upstream.yml` | Runs the check daily. It opens a pull request when an update passes, and an issue when it doesn't. On every push it checks that `custom_components/eufy_sdk` is exactly the pinned release plus the patch. |

## Licence

The integration is [ha-eufy-sdk](https://github.com/mega-yfue/ha-eufy-sdk) (MIT, © mega-yfue), and this
repository is under the same MIT licence in [LICENSE](LICENSE). The patch lists the files it changes.

Not affiliated with eufy, Anker or the official integration project.
