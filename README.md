# eufy-sdk (patched)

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

1. In Home Assistant's marketplace, remove the official **eufy-sdk** integration. Its config entry and
   entities stay; only the files go. Don't restart yet.
2. Add `https://github.com/Danebrouwer97/ha-eufy-sdk-patched` as a custom repository (category
   integration), install **eufy-sdk (patched)**, and restart Home Assistant.

Home Assistant shows the version as `<official>+patched.1`.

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
