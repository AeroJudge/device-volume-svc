# AeroJudge Device Volume Service

Volume/audio packages for AeroJudge judge devices. Bullseye setup and updates use
exactly v2.1. Trixie setup installs the newest stable release whose `package.json`
names both `trixie` and the device's exact board revision, and Trixie updates
install a newer matching release. On Bullseye, app updates preserve an existing
volume installation.

## Versions and hardware

| Version | Supported hardware | Status and instructions |
|---|---|---|
| [v1.0](https://github.com/AeroJudge/device-volume-svc/releases/tag/v1.0) | Legacy rotary volume knob; full PCB range unconfirmed | Preserved source; [historical README](https://github.com/AeroJudge/device-volume-svc/blob/v1.0/README.md) |
| [v2.0](https://github.com/AeroJudge/device-volume-svc/releases/tag/v2.0) | PCB 3.60 and 3.61, with the matching board configuration | Previous release; [version instructions](https://github.com/AeroJudge/device-volume-svc/blob/v2.0/README.md) |
| [v2.1](https://github.com/AeroJudge/device-volume-svc/releases/tag/v2.1) | PCB 3.60 and 3.61 on Bullseye, with the matching board configuration | Current Bullseye release, same runtime files as v2.0; the archive no longer includes this README. [Version instructions](https://github.com/AeroJudge/device-volume-svc/blob/v2.1/README.md) |
| v3.0 | PCB 3.61 on Trixie, with the matching board configuration | In development, not published. The v2.1 volume program, tones and services with a new hardware helper that uses `pinctrl`. This package has not been tested on a device. |

Use `vGENERATION.RELEASE`: v1 is the legacy rotary stack; v2 is the Bullseye
stack; v3 is the Trixie stack for PCB 3.61. v4 is reserved for the
recording-capable service on the future PCB. Increment the release number for
each change: v3.0, v3.1, v3.2.
`package.json` declares the version and the exact supported OS codenames and PCB
revisions. Trixie setup selects a release by those two lists. Keep the
table in sync; new board support requires matching wiring, boot configuration
and dependencies. Legacy code and its updater remain in `v1.0` history.

## Releasing

**Do not push a v3 tag until both Bullseye pins, volume v2.1 and figures v2027.0,
are on `main` and checked on a device.** The pins are in
`device-scripts/judge_setup.sh` and `device-scripts/judge_update.sh`. Without the
volume pin, v3 becomes the latest release and reaches Bullseye devices, where its
helper cannot run.

1. Work in a branch, update metadata and this table, and merge when ready.
2. Push a new `v3.*` tag matching the version in `package.json`.
3. The [workflow](.github/workflows/release.yml) checks source syntax and tag
   agreement, then publishes `volume_service.zip`, `package.json` and `SHA256SUMS`.

The ZIP contains `volume_service/` with runtime files and metadata.
Keep packaging to standard ZIP/checksum commands and preserve released tags/assets.
No separate builder or changelog is needed; the app retains its own changelog.

## Installation essentials

Setup/update scripts consume the published files. Publishing alone does not
update installed devices. Use the board's matching boot configuration and
dependencies. Trixie setup installs any of these that are missing:

```sh
sudo apt install alsa-utils libasound2-plugins python3-evdev raspi-utils-core
```

Installed paths:

- `/usr/local/sbin/aerojudge-audio-hardware` ? root-owned hardware helper.
- `/etc/systemd/system/audio-hardware.service` and `/etc/systemd/system/volume.service`.
- `/var/opt/volume_service/volume.py` and `tone-*.wav`.
- `/boot/firmware/config.txt` on Trixie, `/boot/config.txt` on Bullseye: board-specific GPIO/DAC configuration.

Fresh setup enables the services for the required reboot. On Bullseye, app updates
do not replace an existing volume installation. On Trixie, an update installs a
newer matching release and goes back to the old one if the services do not start.
The controls start at 80%, adjust within 65-100%, and provide directional tone
feedback with hold/repeat support.

Verify checksums when downloading; they do not establish hardware compatibility.
Keep previous packages and matching boot configurations for recovery. Rolling
back the app JAR does not restore the audio stack. Fresh installation of v2.1
and audio/volume operation passed on PCB 3.61 device DPG-131 on 2026-10-22.
This does not establish new PCB 3.60 or legacy coverage.

## Diagnostics

```sh
systemctl status audio-hardware.service volume.service
journalctl -u audio-hardware.service -u volume.service -n 80 --no-pager
amixer -c sndrpihifiberry get Digital
pinctrl get 8
```
