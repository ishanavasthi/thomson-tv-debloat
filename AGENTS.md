# Notes for AI agents (and careful humans)

This repo debloats one TV: a Thomson "SPPL 2K ANDROID TV" (Realtek RTD2841A, Android TV 14, 1 GB RAM).
Start with [`README.md`](README.md) for what was changed and [`docs/GUIDE.md`](docs/GUIDE.md) for how to do things.

## Goals, in order
1. Nothing breaks: Google sign-in, the Play Store, Netflix, JioHotstar, YouTube, Prime Video, DRM playback (Widevine L1), Chromecast, HDMI/AV/tuner inputs, and the remote.
2. Everything is reversible: `restore.sh` must keep working.
3. No ads on the home screen.
4. Speed and free memory (the TV has 1 GB).

## Rules
- **Disable, never uninstall, system apps.** Use `pm disable-user --user 0 <pkg>`, which is undone by `pm enable <pkg>`. Only uninstall user-installed apps, and only when the owner asks.
- **Never touch these:**
  - Google Play Services: `com.google.android.gms`, `com.google.android.gsf`
  - Play Store: `com.android.vending`
  - Chromecast: `com.google.android.apps.mediashell`. The owner said never remove it.
  - Netflix: `com.netflix.ninja` and `com.netflix.tokenmanager`. They are its activation/DRM chain.
  - Remote and voice: `com.google.android.tv.remote.service`, `com.google.android.katniss`, `com.realsil.ota` and `com.google.android.tv.dfuservice`. The TV has a paired Bluetooth remote.
  - Anything `com.realtek.*` except `retailmode` and `leanbacklauncher.partnercustomizer`. These are the TV itself (inputs, picture, settings).
  - `com.android.providers.*`
  - Settings, SystemUI.
  - `apply.sh` refuses this list.
- **Never disable the current Home** (`cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME`) unless another launcher is already set and verified as Home.
- **Change one batch at a time.** After each batch:
  - Home comes up.
  - `logcat -d | grep -E "FATAL|ANR"` is clean.
  - Netflix, JioHotstar and YouTube open.
  - Then record the batch in `lists/` and the README table.
- **Keep the restore path whole:**
  - Add a newly changed setting to `changes/settings-changed.txt`, with its factory value in `tv-backup-public/settings-<ns>.txt`. Leave the factory value out if the key did not exist.
  - Add anything you install to `changes/installed-by-us.txt`.
  - Run `restore.sh --dry-run` after changes.
- **Close debugging when finished:**
  - On the TV, turn Wireless and USB debugging off.
  - Run `adb kill-server` on the computer.
- Screenshots (`exec-out screencap`) show DRM video as black. That is not a playback failure. Check logcat for Widevine `L1` and key grants instead.

## Privacy: this repo is public
Never commit:
- account names or emails
- the TV's device name
- the Wi-Fi name
- IP addresses (write `192.168.1.x`)
- MAC or Bluetooth addresses
- serial numbers or `android_id`
- screenshots or camera photos
- signing keys
- `cleanyourtv` recovery JSONs (`~/.cleanyourtv/*.json`, which contain the TV address)

A raw device snapshot stays local in `tv-backup/` (git-ignored). Only the cut-down `tv-backup-public/` is committed.
Before pushing: `git diff --cached | grep -Ei '192\.168\.[0-9]+\.[0-9]|@gmail|([0-9a-f]{2}:){5}'` must print nothing (except this line itself when AGENTS.md is in the diff).

## Upstream
- The lists and the launcher come from https://github.com/Gathin23/cleanyourtv (pinned at `30b33f18004ff56db85a6c015cdfa75e6cf711fd`). Its `examples/thomson-43rt1055/` is this same TV build.
- Its `AGENTS.md` has more device-safety rules worth reading.
