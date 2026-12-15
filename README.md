# thomson-tv-debloat

Notes, package lists and an undo script from turning off unneeded apps on a Thomson 43-inch Android TV (India).
Apps were switched off, not removed, so those changes roll back from a Mac in a few minutes. The exception: eight user-installed apps were uninstalled on the owner's request (see below); `restore.sh` cannot bring those back.

**Start here:** [`docs/GUIDE.md`](docs/GUIDE.md) (how to connect, re-apply, undo and customise; written for housemates), [`launcher/README.md`](launcher/README.md) (the home screen) and [`AGENTS.md`](AGENTS.md) (rules for AI agents and anyone changing things).

## The TV

| | |
|---|---|
| Model string | `SPPL 2K ANDROID TV` (Thomson 43" FA series, sold in India) |
| Board | Realtek RTD2841A, codename `sauve` |
| Software | Android TV 14, build `UKRE.260524.055` |
| Memory | 1 GB RAM (about 200 MB available before the changes, about 259 MB right after a full reboot with the stock home, about 348 MB with the new launcher) |
| Storage | free space went from 1.07 GB (25%) to 2.0 GB (47%) |
| Home screen | cleanyourtv launcher `com.gathin.tvhome` (stock `com.google.android.tvlauncher` is switched off, not removed) |

This is the same build as the `thomson-43rt1055` list in the cleanyourtv project (see Credits).

## How it was done

Over wireless adb, using only `pm disable-user --user 0`. That switches an app off for the TV's user.
The app stays on the TV and can be switched back on at any time. Disabling never uninstalls anything or clears data.
Afterwards, on the owner's request, eight user-installed apps were uninstalled and the data of the disabled Ambient screensaver was cleared (see "Uninstalled on request").
After each batch the home screen was checked and the log scanned for crashes; after batches 1a to 1c Netflix, Hotstar and YouTube were opened too. Batch 2 has no logged app check yet.

## What was changed

18 apps are switched off now (batches 1a–1c: 12, batch 2: 2 still off, batch 3: 2, the stock launcher, batch 4: 1). (`com.android.tv` was already disabled at the factory and is left as it was.)

| Package | What it is | Batch |
|---|---|---|
| `tv.anoki.acr.anokiacroptin` | Anoki ACR: recognises what is on screen so ads can be targeted | 1a |
| `com.google.android.feedback` | Google "send feedback" / bug-report helper | 1a |
| `com.android.tv.feedbackconsent` | Pop-up asking to share feedback data | 1a |
| `android.autoinstalls.config.rplus.device` | Lets Play silently install partner apps | 1a |
| `com.google.android.syncadapters.calendar` | Google Calendar sync (there is no calendar on this TV) | 1a |
| `com.android.healthconnect.controller` | Health Connect screens (fitness data, meant for phones) | 1a |
| `com.android.health.connect.backuprestore` | Health Connect backup | 1a |
| `com.android.adservices.api` | Android "Privacy Sandbox" ad-targeting API | 1b |
| `com.android.ondevicepersonalization.services` | On-device ad/personalisation engine | 1b |
| `com.android.federatedcompute.services` | Federated learning for ads/personalisation | 1b |
| `com.realtek.retailmode` | Shop-floor demo mode | 1c |
| `com.vewd.core.service` | Vewd browser engine for HbbTV (interactive broadcast TV, not broadcast in India) | 1c |
| ~~`com.google.android.videos`~~ | Google TV / Play Movies. Was disabled, then **uninstalled** on request (see below) | 2 |
| `com.google.android.play.games` | Play Games | 2 |
| ~~`com.realsil.ota`~~ | Firmware updater for Bluetooth remotes. **Re-enabled 2026-12-15**: the TV has a paired Bluetooth LE remote, so it stays on | 2 |
| ~~`com.google.android.tv.dfuservice`~~ | Remote firmware updates and "Find my remote". **Re-enabled 2026-12-15**, same reason | 2 |
| `com.google.android.backdrop` | Ambient screensaver (about 77 MB of RAM while running) | 2 |
| `com.realtek.leanbacklauncher.partnercustomizer` | Only feeds the stock launcher's partner rows and Inputs button | 3 |
| `com.google.android.tvrecommendations` | Stock home's recommendation / "Sponsored" row backend | 3 |
| `com.google.android.tvlauncher` | Stock home screen. Switched off by the launcher installer once the new one became Home | launcher |
| `com.cltv.fast` | Anoki "LiveTV X" free ad-supported channels (registers its own TV input). Real Live TV (`com.realtek.tv`), HDMI, AV and tuner inputs checked working afterwards | 4 |

Batch 3 ([`lists/batch-3-stock-home-feed.txt`](lists/batch-3-stock-home-feed.txt)) was only applied after the new launcher was Home.

## Custom launcher (Home)

Installed 2026-12-15: the **cleanyourtv** launcher, package `com.gathin.tvhome` (625 KB APK), set as Home. It was built on the owner's home server in cleanyourtv's Docker build (`tools/docker-build.sh`, upstream commit `30b33f18004ff56db85a6c015cdfa75e6cf711fd`) and installed with `SKIP_BUILD=1 TV_HOST=<ip:port> launcher/build-and-install.sh`, which also disabled `com.google.android.tvlauncher` and set the new Home.

The only change to cleanyourtv before the build is in `launcher/app/src/main/res/values/config.xml`, saved as [`launcher/config.xml.patch`](launcher/config.xml.patch):

- `dock_apps`: Netflix, JioHotstar (`in.startv.hotstar`), Prime Video, YouTube
- `hidden_apps`: `com.realtek.tv`
- `live_tv_package`: `com.realtek.tv`

The APK is signed with a debug key that lives in the server's Docker volume `cleanyourtv-gradle`. Future updates must be built the same way, or the old app must be uninstalled first (Android refuses an update signed with a different key).
`changes/installed-by-us.txt` lists the launcher so that `restore.sh` can put the stock home back and uninstall it.

The grid under the dock was arranged on the TV (hold OK > Move): YouTube Music first, right after the dock. How to install, rebuild, re-theme or remove the launcher, and why a rebuild on another machine needs an uninstall first (signing key): [`launcher/README.md`](launcher/README.md). The exact APK is attached to this repo's `launcher-3.7-thomson` release.

The exact lists are in [`lists/`](lists/). The evidence behind each one (what depends on it, what it was doing) is in [`docs/audit.md`](docs/audit.md).

## Uninstalled on request

These were uninstalled (not disabled) on 2026-12-15 at the owner's request. **`restore.sh` cannot bring them back; reinstall them from the Play Store on the TV.**
The list is in [`changes/uninstalled-on-request.txt`](changes/uninstalled-on-request.txt).

| Package | What it was |
|---|---|
| `net.froemling.bombsquad` | BombSquad (game) |
| `com.FDGEntertainment.redball4.gp` | Red Ball 4 (game) |
| `com.pirinel.chess` | Chess (game) |
| `com.google.android.videos` | Google TV / Play Movies |
| `ch.protonvpn.android` | Proton VPN |
| `com.mxtech.videoplayer.television` | MX Player |
| `com.graymatrix.did` | ZEE5 |
| `com.sonyliv` | SonyLIV |

Also, the Ambient screensaver's (`com.google.android.backdrop`, disabled) data and cache were cleared with `pm clear`. Re-enabling it works, but it starts like a fresh install.

## Settings changed

| Setting | Before | Now | Why |
|---|---|---|---|
| Window animation scale | 1.0 | 0.5 | Menus and app switches feel quicker |
| Transition animation scale | 1.0 | 0.5 | same |
| Animator duration scale | not set (1.0) | 0.5 | same |
| Screensaver | Ambient (Backdrop) | Colors | Ambient was switched off in batch 2 and is heavy on 1 GB |

## What was deliberately kept, and why

| Package | Why it stays |
|---|---|
| Google Play Services and Play Store | Almost every app needs them, including sign-in and updates |
| `com.netflix.tokenmanager` | Part of Netflix's activation chain with `com.netflix.ninja`; never disabled on its own in any list |
| `com.google.android.apps.mediashell` | Chromecast built-in (casting from phones) |
| YouTube Music (`com.google.android.youtube.tvmusic`) | Kept by choice; first tile in the grid under the dock |
| `com.google.android.tv.remote.service` | Needed for the voice/mic button and the phone remote |
| `com.realsil.ota`, `com.google.android.tv.dfuservice` | Remote firmware updates for the paired Bluetooth remote (re-enabled after a first, wrong guess that the remote was infrared-only) |
| Realtek TV, HDMI, tuner and input packages (`com.realtek.*`, `com.android.providers.tv`) | They are the TV. Disabling them breaks inputs, channels or the Input/Settings buttons |

## How to apply it again

After a factory reset or a firmware update that turned apps back on: connect (see below or [`docs/GUIDE.md`](docs/GUIDE.md)), then

    ./apply.sh --dry-run
    ./apply.sh                 # add --uninstall after a factory reset to remove the apps listed below again

`apply.sh` sets [`lists/settings.txt`](lists/settings.txt), then switches off every package in `lists/batch-*.txt` that is still on. It skips batch 3 until the custom launcher is Home and refuses anything on the protected list in [`AGENTS.md`](AGENTS.md).

## How to undo from a computer

You need a computer (these steps use a Mac; Linux and Windows work the same with their own adb), on the same Wi-Fi as the TV, and the TV remote.

1. Install adb: `brew install android-platform-tools`
2. On the TV, turn on Wireless debugging:
   - Settings > System > About
   - Click **Android TV OS build** 7 times ("You are now a developer")
   - Back to Settings > System > Developer options > **Wireless debugging**: On
   - Choose **Pair device with pairing code**. The TV shows an IP, a pairing port and a 6-digit code.
3. On the Mac, pair (the IP and port below are examples; use the ones on your TV):

       adb pair 192.168.1.x:<pair-port>        # type the 6-digit code when asked

4. Go back one screen on the TV. The main Wireless debugging screen shows a different port (the connect port). Then:

       adb connect 192.168.1.x:<port>
       adb devices                              # the TV should be listed as "device"

   Note: after the TV reboots, network adb may also be available on `192.168.1.x:5555` while debugging is on.
5. Look first, then do it:

       ./restore.sh --dry-run 192.168.1.x:<port>
       ./restore.sh 192.168.1.x:<port>

6. Reboot the TV once.

`restore.sh` turns back on every app that is disabled now but was not disabled at the factory, puts the three animation settings and the screensaver back, then prints `PASS` if the disabled list now equals the factory snapshot.
Details are in [`RESTORE.md`](RESTORE.md). `restore.sh` has been dry-run against the TV but not yet run for real, and its last dry-run predates batch 4: run `./restore.sh --dry-run` again before relying on it.

**Snapshot files.** The script reads the factory snapshot from `tv-backup/` if that folder exists (the original, which is not in this repo because it holds device identifiers). Otherwise it uses [`tv-backup-public/`](tv-backup-public/), a cut-down copy holding only what the script needs. A fresh clone uses the public copy.

### Turn back on just one app

    adb -s 192.168.1.x:<port> shell pm enable <package>

This works only for apps that are still on the TV (disabled). Google TV / Play Movies (`com.google.android.videos`) was uninstalled, so it has to be reinstalled from the Play Store.

### Put the screensaver and animations back by hand

On the TV: Settings > Device Preferences > Screen saver > choose **Ambient** (first turn the app back on: `pm enable com.google.android.backdrop`).
Animations: Developer options > Window animation scale / Transition animation scale / Animator duration scale > **Animation scale 1x**.
Or with adb:

    adb -s 192.168.1.x:<port> shell settings put global window_animation_scale 1.0
    adb -s 192.168.1.x:<port> shell settings put global transition_animation_scale 1.0
    adb -s 192.168.1.x:<port> shell settings delete global animator_duration_scale

### Last resort

Settings > Device Preferences > Reset. This wipes everything: accounts, apps and settings.

## Results

Measured with cleanyourtv's `tools/bench.py` (24 key presses x 2 series), stock home vs the new launcher, on the TV after the debloat. Raw output is in [`docs/bench/`](docs/bench/) (`stock.json`, `cleanyourtv.json`; the TV address is replaced by `<tv>`).

| Measure | Stock home | cleanyourtv launcher |
|---|---|---|
| Launcher memory (PSS) | 75 MB | 39 MB |
| Idle CPU, whole device | 6.2% | 4.0% |
| Idle CPU, launcher | 10.2% | 0% |
| App cold start, p50 | 1690 ms | 695 ms |
| Focus movement finished, p50 | 1204 ms | 713 ms |
| First reacting frame after a key, p50 | 17.5 ms | 120 ms |
| First reacting frame after a key, p95 | 26 ms | 129 ms |
| Jank | 0.08% | 0.12% |
| Free RAM about 1 min after a reboot | about 259 MB (about 200 MB before any change) | about 348 MB |

One trade-off: the stock home reacts to a key sooner (first frame after about 18 ms against about 120 ms), but the new launcher finishes the move faster and uses far less memory. The new launcher's key-to-first-frame delay is about 0.1 s.

## Reboot test

Passed (2026-12-15), twice. With the stock home: after `adb reboot`, every disabled package was still disabled, the animation scales (0.5) and the screensaver (Colors) held, and the stock Home screen came up.
With the new launcher: it came up as Home by itself; Netflix, JioHotstar, YouTube and Prime Video all open from it; no crashes in logcat.

## Known issues (not caused by the debloat)

- **Remote voice (Google Assistant button) does not work.** The voice key is the Assistant button between Vol− and Vol+; it needs the remote's Bluetooth link, while the other buttons also work over infrared. Voice last worked about a year ago, so this predates the changes. Logs show the Bluetooth remote reaches the TV but every connection drops within about 0.1 s (`CONNECTION_FAILED_ESTABLISHMENT`), typical of a stale pairing. Fix: Settings > Remotes & Accessories > the remote > **Forget**, then **Add accessory** and hold **Home, then also Back** for 5–7 s until the light blinks (steps in [`docs/GUIDE.md`](docs/GUIDE.md#remote-voice-and-google-assistant)).
- **Google "Verify it's you" prompt when opening the Play Store.** Google is asking one of the Google accounts on the TV for its password again. It is server-side and unrelated to the debloat. Pressing Back dismisses it; signing in again for that account stops it.
- **JioHotstar "Invalid user session" (HTTP_401).** Already present in the very first screenshot, before any change. Fixed by clearing the app's data and signing in again; the owner confirmed it works.

## Closing the debugging door

After a reboot this TV opens network adb on port 5555 by itself while debugging is on. When you are done with adb:
Settings > System > Developer options > turn **Wireless debugging** off and **USB debugging** off, then restart the TV.

## Repo layout

| Path | What |
|---|---|
| `apply.sh` | Applies the settings and lists again (factory reset, firmware update) |
| `restore.sh`, `RESTORE.md` | The undo script and its plain-language notes |
| `docs/GUIDE.md` | How-to recipes: connect, apply, undo, switch apps on/off, Live TV, remote pairing, close debugging |
| `AGENTS.md` (`CLAUDE.md` points to it) | Rules for AI agents: what never to touch, how to record changes, privacy |
| `launcher/README.md`, `launcher/theme-base/` | Installing, rebuilding, theming and removing the home screen |
| `lists/settings.txt` | The settings `apply.sh` sets |
| `launcher/config.xml.patch` | The one config change made to the cleanyourtv launcher before building it |
| `docs/bench/` | Benchmark output, stock home vs the new launcher |
| `lists/` | The exact packages disabled, per batch |
| `changes/settings-changed.txt` | Settings the script restores |
| `changes/installed-by-us.txt` | Apps we installed (the launcher); the script removes them after restoring the stock home |
| `tv-backup-public/` | Sanitized factory snapshot the script can use |
| `docs/` | Working notes: `audit.md` (26-package evidence audit), `research.md` (what other people did), `launcher-scope.md` (custom launcher scoping), `apply-log.md`, and before/after checks |

Not in the repo (git-ignored on purpose): `tv-backup/` (raw device snapshot), `shots/` (TV screenshots), `repos/` (clones of the projects below), `changes/recovery-*.json`, and the unsanitized originals of `docs/`.
In the `docs/` notes the TV's address is written as `192.168.1.x:<port>` and local paths as `<scratch>` or `<repo>`.

## Credits and sources

- **cleanyourtv** by Gathin23: https://github.com/Gathin23/cleanyourtv, commit `30b33f18004ff56db85a6c015cdfa75e6cf711fd`. The batch 1a to 1c list is based on its `examples/thomson-43rt1055/` list ([PR #634](https://github.com/Gathin23/cleanyourtv/pull/634)), plus Health Connect. The disable/recovery tooling (`tools/disable.sh`) was used to apply it.
- **tv-detox** by Ansub: https://github.com/Ansub/tv-detox, commit `b22a1e368ee56d670d11115d8408e9025488240b`. A small home screen plus a `check.sh` that re-applies settings after updates; used as research for the speed settings (animation scales, background process limit).
- The gist https://gist.github.com/Samraaj/9c3d02af9a4d8573c38fc8ba2db0bf66 for the phone-camera watcher idea and its launcher references.

## Next steps / not done yet

- **Close the debugging port** when nobody needs adb: see "Closing the debugging door" above.
- **Play Store install test**: the owner will install an app from the Play Store to confirm installs still work.
- **Remote voice**: re-pair the remote (Known issues above).
- **Optional: free about 31 MB** by removing LiveTV X's update (`pm uninstall-system-updates com.cltv.fast`; it stays disabled). See [`docs/GUIDE.md`](docs/GUIDE.md#live-tv).
- **Optional: a real `restore.sh` run** to prove rollback end to end (then `apply.sh` and the launcher install put everything back).
- **DRM / playback: done.** Netflix playback verified by the owner (picture and sound, HD), logs show Widevine L1 and licence keys granted, JioHotstar confirmed after the data clear and sign-in.
