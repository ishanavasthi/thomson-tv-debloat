# thomson-tv-debloat

Notes, package lists and an undo script from turning off unneeded apps on a Thomson 43-inch Android TV (India).
Nothing was uninstalled. Every change can be rolled back from a Mac in a few minutes.

## The TV

| | |
|---|---|
| Model string | `SPPL 2K ANDROID TV` (Thomson 43" FA series, sold in India) |
| Board | Realtek RTD2841A, codename `sauve` |
| Software | Android TV 14, build `UKRE.260524.055` |
| Memory | 1 GB RAM (about 210 MB free on the stock home screen) |
| Home screen | stock `com.google.android.tvlauncher` (unchanged) |

This is the same build as the `thomson-43rt1055` list in the cleanyourtv project (see Credits).

## How it was done

Over wireless adb, using only `pm disable-user --user 0`. That switches an app off for the TV's user.
The app stays on the TV and can be switched back on at any time. Nothing was uninstalled, and no app data was cleared.
After each batch the home screen was checked and the log scanned for crashes; after batches 1a to 1c Netflix, Hotstar and YouTube were opened too. Batch 2 has no logged app check yet.

## What was changed

17 apps switched off, in four batches. (`com.android.tv` was already disabled at the factory and is left as it was.)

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
| `com.google.android.videos` | Google TV / Play Movies app and its two TV inputs | 2 |
| `com.google.android.play.games` | Play Games | 2 |
| `com.realsil.ota` | Firmware updater for Bluetooth remotes (this remote is infrared) | 2 |
| `com.google.android.tv.dfuservice` | Remote firmware updates and "Find my remote" | 2 |
| `com.google.android.backdrop` | Ambient screensaver (about 77 MB of RAM while running) | 2 |

The exact lists are in [`lists/`](lists/). The evidence behind each one (what depends on it, what it was doing) is in [`docs/audit.md`](docs/audit.md).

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
| YouTube Music (`com.google.android.youtube.tvmusic`) | Kept by choice |
| `com.google.android.tv.remote.service` | Needed for the voice/mic button and the phone remote |
| Realtek TV, HDMI, tuner and input packages (`com.realtek.*`, `com.android.providers.tv`) | They are the TV. Disabling them breaks inputs, channels or the Input/Settings buttons |
| `com.google.android.tvrecommendations` and `com.realtek.leanbacklauncher.partnercustomizer` | The stock launcher (Home) reads them for its rows. Only safe to turn off after a different launcher is Home |
| `com.cltv.fast` | Free-channel Live TV add-on tied into the Live TV app. **Pending check**; it is not disabled until that is looked at |

## How to undo from this Mac

You need a Mac, the TV and the Mac on the same Wi-Fi, and the TV remote.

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
Details are in [`RESTORE.md`](RESTORE.md).

**Snapshot files.** The script reads the factory snapshot from `tv-backup/` if that folder exists (the original, which is not in this repo because it holds device identifiers). Otherwise it uses [`tv-backup-public/`](tv-backup-public/), a cut-down copy holding only what the script needs. A fresh clone uses the public copy.

### Turn back on just one app

    adb -s 192.168.1.x:<port> shell pm enable <package>

For example `pm enable com.google.android.videos` brings back the Google TV / Play Movies app.

### Put the screensaver and animations back by hand

On the TV: Settings > Device Preferences > Screen saver > choose **Ambient** (first turn the app back on: `pm enable com.google.android.backdrop`).
Animations: Developer options > Window animation scale / Transition animation scale / Animator duration scale > **Animation scale 1x**.
Or with adb:

    adb -s 192.168.1.x:<port> shell settings put global window_animation_scale 1.0
    adb -s 192.168.1.x:<port> shell settings put global transition_animation_scale 1.0
    adb -s 192.168.1.x:<port> shell settings delete global animator_duration_scale

### Last resort

Settings > Device Preferences > Reset. This wipes everything: accounts, apps and settings.

## Repo layout

| Path | What |
|---|---|
| `restore.sh`, `RESTORE.md` | The undo script and its plain-language notes |
| `lists/` | The exact packages disabled, per batch |
| `changes/settings-changed.txt` | Settings the script restores |
| `tv-backup-public/` | Sanitized factory snapshot the script can use |
| `docs/` | Working notes: `audit.md` (26-package evidence audit), `research.md` (what other people did), `launcher-scope.md` (custom launcher scoping), `apply-log.md`, and before/after checks |

Not in the repo (git-ignored on purpose): `tv-backup/` (raw device snapshot), `shots/` (TV screenshots), `repos/` (clones of the projects below), `changes/recovery-*.json`, and the unsanitized originals of `docs/`.
In the `docs/` notes the TV's address is written as `192.168.1.x:<port>` and local paths as `<scratch>` or `<repo>`.

## Credits and sources

- **cleanyourtv** by Gathin23: https://github.com/Gathin23/cleanyourtv, commit `30b33f18004ff56db85a6c015cdfa75e6cf711fd`. The batch 1a to 1c list is based on its `examples/thomson-43rt1055/` list ([PR #634](https://github.com/Gathin23/cleanyourtv/pull/634)), plus Health Connect. The disable/recovery tooling (`tools/disable.sh`) was used to apply it.
- **tv-detox** by Ansub: https://github.com/Ansub/tv-detox, commit `b22a1e368ee56d670d11115d8408e9025488240b`. A small home screen plus a `check.sh` that re-applies settings after updates; used as research for the speed settings (animation scales, background process limit).
- The gist https://gist.github.com/Samraaj/9c3d02af9a4d8573c38fc8ba2db0bf66 for the phone-camera watcher idea and its launcher references.

## Next steps / not done yet

- **Custom launcher.** Not installed. The one in cleanyourtv (`launcher/`) must be built first and needs JDK 17+ and the Android SDK, or Docker; see [`docs/launcher-scope.md`](docs/launcher-scope.md). Easier alternatives from the Play Store: Projectivy Launcher or FLauncher. Once one of them is Home, `tvrecommendations` and `partnercustomizer` can be looked at again.
- **DRM playback check.** TODO: fill in. Netflix, Hotstar and YouTube opened without crashes after batches 1a to 1c (batch 2 has no logged app check yet; see [`docs/apply-log.md`](docs/apply-log.md)); only YouTube playback was confirmed. Still to confirm on the TV with the remote: protected playback (Netflix and Hotstar titles, Widevine) after a full reboot.
- **`com.cltv.fast`.** Pending check (see above).
