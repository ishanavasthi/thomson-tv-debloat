# The home screen (cleanyourtv launcher)

The TV's Home is the **cleanyourtv** launcher, package `com.gathin.tvhome`, version 3.7 (versionCode 16), built from
https://github.com/Gathin23/cleanyourtv at commit `30b33f18004ff56db85a6c015cdfa75e6cf711fd` (MIT licence) with one
change, [`config.xml.patch`](config.xml.patch):

- **Dock** (the bar at the bottom of the top section): Netflix, JioHotstar, Prime Video, YouTube.
- **Hidden tile:** `com.realtek.tv` (the TV's own Live TV app). It is still reachable from the **Inputs** button at the top.
- **Live TV entry:** `com.realtek.tv`, offered at the end of the Inputs menu.

The grid below the dock was arranged on the TV itself (hold OK on a tile > **Move**). Its order on 2026-12-15:
YouTube Music, BrowseHere, Media Player, Google Play Store, then Settings and Airtel Xstream Play.
That order lives in the launcher's own data on the TV, so it is lost if the launcher is uninstalled or its data is cleared. Redo it by hand.

## Daily use

| You want to | Do this on the remote |
|---|---|
| Move a tile | Highlight it, hold **OK**, choose **Move**, use the arrows, press **OK** |
| Open an app's info / uninstall it | Hold **OK** on its tile, choose **App info** |
| Switch to HDMI / AV / Live TV | **Inputs** at the top of Home |
| Launcher's own settings | Hold **OK** on the Settings button at the top |

## Install it (on this TV, or again after a factory reset)

You need a computer with `adb` connected to the TV ([`docs/GUIDE.md`](../docs/GUIDE.md), "Connect a computer to the TV"),
`git` and Python 3. The installer is cleanyourtv's own script; it installs the APK, gives it the permissions it needs,
sets it as Home, checks it, and only then switches the stock home off.

1. Get the cleanyourtv tools at the same commit and set up their Python environment:

       git clone https://github.com/Gathin23/cleanyourtv.git
       cd cleanyourtv
       git checkout 30b33f18004ff56db85a6c015cdfa75e6cf711fd
       python3 -m venv tools/venv && tools/venv/bin/pip install -r tools/requirements.txt

2. Get the APK. Either download the ready-made one, or build it (next section).
   - Ready-made: the `launcher-3.7-thomson` release of this repo has `app-release.apk`.
     Check it: `shasum -a 256 app-release.apk` must print
     `724879f7599fb9b1ea3a2d53b13993015d0a522b7997426405891ed2908762a7`.
     Put it where the installer looks:

         mkdir -p launcher/app/build/outputs/apk/release
         cp ~/Downloads/app-release.apk launcher/app/build/outputs/apk/release/app-release.apk

3. Install (replace the address with the TV's):

       adb connect 192.168.1.x:5555
       SKIP_BUILD=1 TV_ADB_BINARY="$(command -v adb)" TV_HOST=192.168.1.x:5555 launcher/build-and-install.sh

   `TV_ADB_BINARY` makes cleanyourtv's tools use your already connected adb (this is how it was installed). Without it they use
   their own Python adb client, which needs plain port 5555 and shows a new "Allow debugging?" prompt on the TV.

4. Press Home on the remote. Then run `./apply.sh` from this repo once more: it now also applies batch 3.

## Build it yourself

Needs Docker (any Mac or Linux machine; Windows has `docker-build.ps1`). From the cleanyourtv clone of step 1:

    git apply /path/to/thomson-tv-debloat/launcher/config.xml.patch
    tools/docker-build.sh            # first run downloads Gradle and the Android SDK, a few minutes

The APK lands in `launcher/app/build/outputs/apk/release/app-release.apk`; install it with step 3.
If the Gradle download times out on the first run, run it again.

### Signing: why an update can be refused

Android only installs an update over an installed app if both are signed with the same key. The APK on the TV is signed
with a debug key that exists only on the owner's build machine (inside its `cleanyourtv-gradle` Docker volume). The key is
private and not in this repo. An APK you build on another machine has a different key, so `pm install` refuses it as an
update (`INSTALL_FAILED_UPDATE_INCOMPATIBLE`). Then:

1. Put the stock home back first, so the TV is never left without one:

       adb -s <tv> shell pm enable com.google.android.tvlauncher
       adb -s <tv> shell cmd package set-home-activity com.google.android.tvlauncher/.MainActivity

2. Uninstall the old launcher: `adb -s <tv> shell pm uninstall com.gathin.tvhome`
3. Install yours with step 3 above, then redo the tile order on the TV.

The release APK of this repo is signed with the same key as the one on the TV, so installing it never hits this problem.

## Change the look or the dock without rebuilding (themes)

A theme is a folder with a `config.json` (and optionally wallpapers). Pushing one overlays the built-in config: a key the
theme leaves out keeps this TV's value, but most shipped themes set their own `dock_apps` (and `default` also sets
`hidden_apps`), which would replace this TV's dock and bring the Live TV tile back. So **merge this TV's two keys into any
theme before pushing it**. [`theme-base/config.json`](theme-base/config.json) holds exactly those two keys.

Example: the `aurora` theme with this TV's dock, from the cleanyourtv clone:

    cp -R themes/aurora ~/my-theme
    # merge our two keys into the theme's config.json (theme-base wins):
    python3 -c 'import json,sys; t=json.load(open(sys.argv[1])); t.update(json.load(open(sys.argv[2]))); json.dump(t,open(sys.argv[1],"w"),indent=2)' \
        ~/my-theme/config.json /path/to/thomson-tv-debloat/launcher/theme-base/config.json
    TV_ADB_BINARY="$(command -v adb)" TV_HOST=192.168.1.x:5555 tools/theme.sh ~/my-theme

- Back to the built-in look: `TV_ADB_BINARY="$(command -v adb)" TV_HOST=... tools/theme.sh --reset`
- Every key is listed in cleanyourtv's `themes/README.md`. Useful ones: `dock_apps` (change the dock), `hidden_apps`,
  `columns`, `rows_below_dock` (0, the built-in value, keeps the grid below the screen edge: scroll down to it), `reduced_motion`, `wallpaper`.
- On a 1 GB TV, prefer a theme with a single `wallpaper.jpg` or none. Rotating wallpaper collections and glass effects
  cost memory and GPU time.
- Pushing a theme also clears column and motion choices made in Launcher settings on the TV. The tile order may need redoing.

Changing the dock permanently (so it survives a theme reset) means editing `dock_apps` in `config.xml.patch`, rebuilding, and
reinstalling. Mind the signing note above.

## Remove it

`./restore.sh` (repo root) puts the stock home back and then uninstalls this launcher. By hand: the two commands in signing
step 1, then `adb -s <tv> shell pm uninstall com.gathin.tvhome`.
