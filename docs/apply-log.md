<!-- Sanitized copy of the original working note: absolute paths -> <scratch>/<repo>, TV address -> 192.168.1.x:<port>. -->
# Apply log - Thomson SPPL 2K (192.168.1.x:<port>), 2026-12-15

Pre-check: `pm list packages -d` printed exactly `package:com.android.tv`. OK.
Env: TV_ADB_BINARY=/opt/homebrew/bin/adb TV_HOST=192.168.1.x:<port>; run from REPO. No override env vars set. No TVINPUT_ALLOW used (retailmode was not skipped).

## Batch 1a - telemetry
- Command: `tools/disable.sh $W/lists/batch-1a-telemetry.txt` (exit 0)
- Script output: recorded 8 packages (7 listed + the stock launcher as HOME holder) -> ~/.cleanyourtv/recovery-<ip>-<id>.json; HOME before: com.google.android.tvlauncher/.MainActivity.
- Took (7/7, each "new state: disabled-user"): tv.anoki.acr.anokiacroptin, com.google.android.feedback, com.android.tv.feedbackconsent, android.autoinstalls.config.rplus.device, com.google.android.syncadapters.calendar, com.android.healthconnect.controller, com.android.health.connect.backuprestore. Skipped: none.
- pm list -d contains all 7 (+ com.android.tv).
- Home: mFocusedApp = com.google.android.tvlauncher/.MainActivity; shots/1a-after-batch-1a-telemetry.png (550125 B) shows normal home with Favorite Apps row.
- Logcat (FATAL EXCEPTION|has died|ANR in): no FATAL/ANR. One line: `Process com.android.vending:background (pid 3187) has died: prcl BFGS` (normal background-process reap, not a crash).

## Batch 1b - adservices
- Command: `tools/disable.sh $W/lists/batch-1b-adservices.txt` (exit 0); record ~/.cleanyourtv/recovery-<ip>-<id>.json
- Took (3/3): com.android.adservices.api, com.android.ondevicepersonalization.services, com.android.federatedcompute.services. Skipped: none.
- pm list -d contains all 3 (+ earlier 7 + com.android.tv = 11).
- Home: tvlauncher focused; shots/1b-after-batch-1b-adservices.png (557892 B) normal home.
- Logcat: no FATAL/ANR. "has died" lines, all cached-empty-process reaping (cch/CEM), not crashes: com.realtek.tv (pid 3748, cch+5 CEM), com.google.process.gapps (pid 2944, cch+35 CEM), com.google.process.gservices (pid 2807, cch+25 CEM). No system_server/systemui/tvlauncher lines.

## Batch 1c - demo / HbbTV
- Command: `tools/disable.sh $W/lists/batch-1c-demo-hbbtv.txt` (exit 0); record ~/.cleanyourtv/recovery-<ip>-<id>.json
- Took (2/2): com.realtek.retailmode, com.vewd.core.service. Skipped: none (retailmode NOT skipped by the TV_INPUT_HARDWARE check, so the TVINPUT_ALLOW=1 re-run was not needed/not done).
- pm list -d = com.android.tv + 12 listed packages (13 lines).
- Home: tvlauncher focused; shots/1c-after-batch-1c-demo-hbbtv.png (406722 B) normal home.
- Logcat: no FATAL EXCEPTION / has died / ANR lines at all.
- tv_input check: set of TvInputService components/HW ids in `dumpsys tv_input` identical to tv-backup/tv_input.txt (diff empty). All present: com.realtek.tv.passthrough (HDMI x3 HW151519488/744/520000, AV HW50593792, DP, VGA, YPP), com.realtek.dtv (HW33685504/505), com.realtek.tv.atv (HW33619968), dtmb, atsc, isdb, com.google.android.videos TvInputService. Nothing missing.

## App checks (after all three lists; monkey LEANBACK_LAUNCHER, 15 s wait)
- com.netflix.ninja: mFocusedApp com.netflix.ninja/.MainActivity at 15 s and still after logcat grep; screenshot 0 B (normal, DRM); no FATAL. PASS.
- in.startv.hotstar: mFocusedApp in.startv.hotstar/com.hotstar.MainActivity; screenshot 45220 B shows "Invalid user session ... HTTP_401 / Retry" (app-level sign-in problem). The pre-change shots/02-before-in.startv.hotstar.png shows the identical screen, so it is pre-existing, not caused by the debloat. App stayed foreground, no FATAL. PASS (with the pre-existing 401 caveat).
- com.google.android.youtube.tv: mFocusedApp .../activity.MainActivity; screenshot 422525 B shows YouTube Premium home (signed in, recommended rows). No FATAL. PASS.
- YouTube playback: `am start -a VIEW -d https://www.youtube.com/watch?v=aqz-KE-bpKQ`; after 25 s mFocusedApp still youtube.tv MainActivity; no account picker. media_session youtube.tv: active=true, state=PLAYING(3), metadata "Big Buck Bunny 60fps 4K - Official Blender Foundation Short Film". shots/3-youtube-playback.png is all black (5336 B) - video plays on the hardware overlay, not captured by screencap; playback judged from media_session. (YouTube does not refresh position in its session; state stayed 3 on re-checks 13 s later.)
- Finished with KEYCODE_HOME: mFocusedApp = com.google.android.tvlauncher/.MainActivity.
- Google account count: `dumpsys account | grep -c "type=com.google"` = 3 (baseline 1 or more). OK.
- Logcat over the whole run: no FATAL EXCEPTION or ANR in anything; no "has died" for system_server/tvlauncher/gms/vending/systemui/netflix/hotstar/youtube other than the vending:background and gapps/gservices cached-process lines above.

## Settings (one call each)
- window_animation_scale 0.5 -> read back 0.5
- transition_animation_scale 0.5 -> read back 0.5
- animator_duration_scale 0.5 -> read back 0.5
- changes/settings-changed.txt written with the three `global <name>` lines.
(Pre-change values per the script record: window 1.0, transition 1.0, animator unset/null.)

## End
- `sleep 15`, `adb shell sync` (rc 0).
- `restore.sh --dry-run`: "packages to enable: 12" = exactly the 12 listed packages (autoinstalls, adservices.api, federatedcompute, healthconnect.backuprestore, healthconnect.controller, ondevicepersonalization, tv.feedbackconsent, google.android.feedback, syncadapters.calendar, retailmode, vewd.core.service, anoki.acr); com.android.tv not touched. Settings: window and transition -> 1.0, animator_duration_scale -> delete. Step 3 skipped (no installed-by-us entries). It ended with "FAIL: disabled set differs from the snapshot", which is the expected result of a dry run (nothing re-enabled). Dry run only; real restore NOT run.

## Addendum 2026-12-15 (after the first commit)
- `com.realsil.ota` and `com.google.android.tv.dfuservice` re-enabled: the TV has a paired Bluetooth LE remote (the earlier "infrared" note was wrong).
- Uninstalled on request: BombSquad, Red Ball 4, Chess, `com.google.android.videos`. Ambient screensaver data/cache cleared (`pm clear`).
- Storage free 1.07 GB (25%) -> 1.85 GB (44%). MemAvailable about 200 MB before, about 259 MB after a full reboot.
- Reboot test PASSED: disabled packages stayed disabled, animation scales and screensaver held, stock Home came up.
- Netflix playback verified (HD, Widevine L1, licence keys granted). JioHotstar had a pre-existing HTTP_401 session error; app data cleared, sign-in pending.
