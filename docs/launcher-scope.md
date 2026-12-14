<!-- Sanitized copy of the original working note: absolute paths -> <scratch>/<repo>, TV address -> 192.168.1.x:<port>. -->
# cleanyourtv launcher on Thomson SPPL 2K (sauve, RTD2841A, Android TV 14) - scoping note
Read-only research, 2026-12-15: nothing built/installed/downloaded, no adb run, TV and repo untouched.
Paths are relative to the repo root (scratchpad clone `.../repos/cleanyourtv`). "(est.)" = my estimate, not in the repo.
Closest precedent: examples/thomson-43rt1055/ is the SAME model string, device `sauve`, RTD2841A, Android TV 14, 1 GB,
1280x720 @ 213 dpi, plain com.google.android.tvlauncher, no setupwraith handover (debloat.txt:1-12, tv.json:2-5), applied and
reboot-checked on a real unit with the launcher installed (debloat.txt:19-21).

## 1. Build prerequisites
- Needed: JDK 17 (README.md:172 allows 17-22, full JDK with jlink; 23+ breaks Gradle 8.9), Gradle 8.9 via wrapper
  (launcher/gradle/wrapper/gradle-wrapper.properties:3), AGP 8.5.2 (launcher/build.gradle:2), Android SDK platform 34
  (launcher/app/build.gradle:7) and build-tools 34.0.0 (any 34.x; README.md:172, tools/docker/Dockerfile:10-11). minSdk 26
  (app/build.gradle:14) is below the TV's API 34, so the SDK pre-flight passes.
- Script auto-detects only a JDK 17 and an SDK at ~/Library/Android/sdk or Homebrew cmdline-tools (build-and-install.sh:66-82).
- ALREADY on this Mac: Docker CLI 29.8.2 (daemon state not checked; OrbStack is in /opt/homebrew/Caskroom); adb at /opt/homebrew/bin/adb;
  tools/venv in the clone with adb_shell 0.4.4 (tv.py imports it even with TV_ADB_BINARY, tools/tv.py:364-366); ~/.android/adbkey only.
- MISSING on this Mac: any JDK (`java -version` and `java_home -V` both "Unable to locate a Java Runtime"; no openjdk/temurin/zulu cask or
  keg), any Android SDK (ANDROID_HOME/ANDROID_SDK_ROOT empty, ~/Library/Android/sdk absent, no sdkmanager), platform 34, build-tools 34.0.0,
  ~/.gradle and a debug.keystore.
- Native route downloads (est.): openjdk@17 ~300 MB, cmdline-tools ~150 MB, platform-34 ~65 MB, build-tools ~60 MB, Gradle ~130 MB,
  AGP/AndroidX deps a few hundred MB = about 1 GB (commands: docs/launcher.md:20-22).
- Docker route avoids a local JDK/SDK: image has JDK 17, SDK 34, build-tools 34.0.0, "Docker and nothing else" (tools/docker-build.md:3-5).
  First run builds a ~1.5 GB image plus the Gradle download (docker-build.md:22) = about 2 GB (est.). Apple silicon forces linux/amd64 via Rosetta
  (docker-build.sh:57-63; docker-build.md:35-40; ~7 min first, under 1 min later). Install with `SKIP_BUILD=1 TV_HOST=... launcher/build-and-install.sh`
  (docker-build.md:55-60; build-and-install.sh:55,99-101). Debug-signing key differs between Docker and native builds; build one way only
  (docker-build.md:69-78). First install here has no conflict.

## 2. What launcher/build-and-install.sh does to the TV, in order
Env read: TV_HOST (required, :5), TV_ADB_BINARY (via tv.py:364), SKIP_BUILD (:56), LAUNCHER_APPLICATION_ID (:32), STOCK_LAUNCHER (:107,115),
JAVA_HOME/ANDROID_HOME (:66-82), BOOT_LISTING (:93), INPUT_KEY_SERVICE / HOME_KEY_SERVICE (:333-334), RESTORE_KEY_SERVICES (:345). FORCE_HOME is not read here (tools/disable.sh only, disable.sh:41-45).
 1. `getprop ro.build.version.sdk`; abort before anything is pushed if below minSdk (:16-23).
 2. `./gradlew assembleRelease` (:97), skipped with SKIP_BUILD=1.
 3. `cmd package resolve-activity --brief -a MAIN -c HOME` (:116). tvlauncher is in KNOWN_STOCK_LAUNCHERS (:111) so it becomes STOCK_LAUNCHER.
    Unknown owner (chooser, setupwraith, other launcher) stops the script before any change (:122-155).
 4. b64push the APK to /data/local/tmp/tvhome.apk (:177), then `pm install -r ...; rm -f ...` (:180). Failure exits with stock untouched (:182-191).
 5. `am force-stop com.gathin.tvhome`; rewrites accessibility settings only if a helper was already listed (:197).
 6. `am start -W -a MAIN -c HOME -n com.gathin.tvhome/.MainActivity`; needs "Status: ok", else exit with stock still enabled (:208-217).
 7. Batch (:218-222): `pm grant com.gathin.tvhome ACCESS_FINE_LOCATION`; `cmd package compile -m speed -f com.gathin.tvhome`;
    `pm disable-user --user 0 com.google.android.tvlauncher` (:175).
 8. `cmd package set-home-activity --user 0 com.gathin.tvhome/.MainActivity`, result read (:228); re-query Home (:273).
 9. Home guard: if Home is not ours -> `pm enable --user 0 <stock>`, set-home-activity back, re-check, write recovery commands to
    ~/cleanyourtv-handover-<ip>.txt if still wrong, exit 1 (:243-266, 290-311).
10. Only with INPUT_KEY_SERVICE=1 / HOME_KEY_SERVICE=1: appops AUTO_START (TCL-only effect) and `settings put secure enabled_accessibility_services`
    / `accessibility_enabled 1` (:329-334).
11. Always: `pm revoke com.gathin.tvhome android.permission.WRITE_SECURE_SETTINGS` (grant with RESTORE_KEY_SERVICES=1) plus a dumpsys check; exit 1 if
    the marker is missing (:343-365).
- Disables only com.google.android.tvlauncher. Never touches setupwraith (only suggests it when Home is lost, :306-307); it does not claim HOME here.
- Transport: works with TV_ADB_BINARY wireless debugging. Everything goes through tv.py; the native adapter runs `adb -s <serial> shell/push` on the
  paired connection, never `adb tcpip` and no port 5555 (tools/native-adb.md:25-37; tools/tv.py:304-352,364-366). Not `adb install`: base64 chunks +
  `pm install`. Native shell commands cap at 4088 B (tv.py:309-317), so the ~609 KB APK is ~200 `adb shell` calls (est., b64push.py:150): slow, fine.
  Keep Wi-Fi up: Wireless debugging drops with Wi-Fi/reboot and changes port (TROUBLESHOOTING.md:92-93,813); close it after (native-adb.md:43-46).

## 3. Documented undo
- `TV_HOST=<ip> tools/restore.sh examples/thomson-43rt1055/debloat.txt` (docs/restore.md:5-10; debloat.txt:7). It replays ~/.cleanyourtv/ records
  (restore.md:24-33), keyed by IP not wireless port (tools/recovery.py:147-153,217-222). With NO record (launcher-only install) it enables every
  listed package, sets Home from tvlauncher and resets animation scales (recovery.py:626-660; restore.md:77-81).
- The exact commands that make tvlauncher Home again (rollback_home, build-and-install.sh:258-259; recovery.py:654-658):
    tools/tv.py 'pm enable --user 0 com.google.android.tvlauncher'
    tools/tv.py 'cmd package set-home-activity --user 0 $(cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME com.google.android.tvlauncher | tail -n 1)'
    tools/tv.py 'cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME'   # check
- Removing com.gathin.tvhome: restore does NOT remove it; "remove it from the TV's Settings -> Apps" (docs/restore.md:137-138). No adb removal command is
  documented, and DOS-AND-DONTS.md:19-21 says no `pm uninstall` (about disabling stock packages). My inference only: `pm uninstall com.gathin.tvhome`
  would be an ordinary user-app uninstall. Screensaver leftover only if Clock was chosen (restore.md:142-147).

## 4. Config that matters (launcher/app/src/main/res/values/config.xml)
- dock_apps (:20-25) and columns (:441): dock always has `columns` slots, tiles shrink from 5 up (~144 dp at 5 on 1080p, :439-441). UI here is
  ~962x541 dp (my arithmetic), so 5 fits. fill_dock (:29) avoids gaps.
- hidden_apps (:32-35) and live_tv_package (:38) default to MediaTek tvcenter and must become com.realtek.tv, as the sauve folder does
  (examples/thomson-43rt1055/config.json:2-3; debloat.txt:13,15). Inputs menu (show_inputs_pill :397) switches HDMI/AV via com.realtek.tv.passthrough;
  all HDMI ports read connected-standby; Live TV row reopens the last input until channels are scanned (debloat.txt:41-46). Leave live_tv_input_id (:78) empty.
- Remote helpers: INPUT_KEY_SERVICE (input_key_keycodes :214, handle_view_inputs :221, app_keys :255), HOME_KEY_SERVICE (settings_key_scancodes :178,
  settings_key_keycodes :187, power_on_home :270). Risks: a bound key-filter helper can kill held-key repeat (config.xml:123-132 key_filter;
  TROUBLESHOOTING.md:2073-2084); WRITE_SECURE_SETTINGS is revoked unless RESTORE_KEY_SERVICES=1 (config.xml:203-207; build-and-install.sh:335-352).
  On the sauve unit Input, Settings, app buttons and mic worked with the launcher installed (debloat.txt:19-21) and Realtek's globalkeyhandler opens
  com.realtek.tv/.SelectInputActivity on Input (debloat.txt:26-27). The header does not say helpers were used: install with none first, add only if a key is dead.
- Proposed edit, NOT applied (dock = first 5 favourites, in order):
```diff
--- launcher/app/src/main/res/values/config.xml
     <string-array name="dock_apps">
-        <item>com.netflix.ninja</item>
-        <item>com.amazon.amazonvideo.livingroom</item>
-        <item>com.google.android.youtube.tv</item>
-        <item>in.startv.hotstar</item>
+        <item>com.netflix.ninja</item>
+        <item>in.startv.hotstar</item>
+        <item>com.amazon.amazonvideo.livingroom</item>
+        <item>com.google.android.youtube.tv</item>
+        <item>com.sonyliv</item>
     </string-array>
     <string-array name="hidden_apps">
-        <item>com.mediatek.wwtv.tvcenter</item>
-        <item>com.mitv.gallery</item>
+        <item>com.realtek.tv</item>
     </string-array>
-    <string name="live_tv_package" translatable="false">com.mediatek.wwtv.tvcenter</string>
+    <string name="live_tv_package" translatable="false">com.realtek.tv</string>
-    <integer name="columns">4</integer>
+    <integer name="columns">5</integer>
```
  ZEE5, Airtel Xstream, YouTube Music fall into the grid. No-rebuild option: the same keys as a theme config.json (config.xml:3-5).

## 5. Risks specific to this TV (TROUBLESHOOTING.md/launcher.md have no rtd28/sauve text; evidence = sibling folder + generic sections)
- Buttons only stock answered: none reported on sauve (debloat.txt:19-21). Other boards hard-code tvlauncher (Philips Menu key, TROUBLESHOOTING.md:1770-1777,
  no config fix) or route vendor keys through the stock home (2086-2093, 2144-2147). Test Input, Settings, Menu and all app buttons on the real remote.
- Power-on landing: undocumented for sauve. Sibling Hikeen rtd285o (Android 9) lands on the last input after a cold power cycle; its fix was power_on_home +
  power_on_home_always + HOME_KEY_SERVICE=1 + key_filter false (examples/hikeen-smart-rtd285o/README.md:41-47; config.xml:270-274). Expect the same until tested.
- Blank/chooser Home: stock is disabled; if ours fails, FallbackHome answers (TROUBLESHOOTING.md:3088-3095). The script auto-rolls back on wrong Home
  (:290-311) but recovery needs ADB, so run it with the Wireless debugging port and Wi-Fi stable.
- 720p UI: no repo doc beyond the sibling note (debloat.txt:4). Launcher draws in dp; banners want xhdpi or better (docs/launcher.md:175-177). Check visually;
  fall back to columns 4 (default).
- RAM: ~210 MB free on stock Home (debloat.txt:4). Launcher ~609 KB, plain Java, no network permission, no background services (launcher.md:5-6). Keep
  advanced_effects off (config.xml:445; launcher.md:95), wallpaper_true_color false (:414); reduced_motion (:490) or animations off if it stutters
  (TROUBLESHOOTING.md:2995-3025).
- Rows/"sponsored": stock rows come from tvrecommendations and Realtek partnercustomizer (debloat.txt:59,82); this launcher has no such row (no network permission).

## 6. Lighter alternatives the repo documents
- Keep stock launcher, debloat only: `tools/disable.sh examples/thomson-43rt1055/debloat.txt` with the last two lines (partnercustomizer, tvlauncher;
  debloat.txt:81-83) commented out. README.md:122-123 treats debloat and launcher as separable half-measures; undo via restore.sh (restore.md:5-10).
- Stock stays Home, this launcher redirected on top: `STOCK_LAUNCHER=none HOME_KEY_SERVICE=1 launcher/build-and-install.sh` with `stock_home_redirect` =
  com.google.android.tvlauncher (build-and-install.sh:107-114,293-297; config.xml:262; firmware-updates.md:88-95; TROUBLESHOOTING.md:1336-1345). Costs the key
  filter and still needs the JDK/SDK or Docker build. Check later with `tools/check.py <list> com.google.android.tvlauncher` (firmware-updates.md:95-100).
