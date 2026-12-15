# How-to guide

Step-by-step recipes for anyone looking after this TV: housemates, a laptop that is not the owner's, or an AI agent.
Everything is done from a computer on the same Wi-Fi as the TV, using `adb`. Nothing here needs a password or account.

In the commands, replace `192.168.1.x:5555` with the TV's address (see "Connect", step 4).

## Connect a computer to the TV

1. Install adb.
   - Mac: `brew install android-platform-tools`
   - Linux: `sudo apt install adb`
   - Windows: [Platform tools](https://developer.android.com/tools/releases/platform-tools)
2. Clone this repo: `git clone https://github.com/ishanavasthi/thomson-tv-debloat.git && cd thomson-tv-debloat`
3. On the TV, turn on developer options (only needed once):
   - Settings > System > About
   - Select **Android TV OS build** 7 times until it says "You are now a developer".
4. On the TV, open Settings > System > Developer options and turn **USB debugging** and **Wireless debugging** on.
   The Wireless debugging screen shows the TV's IP address and a port.
5. The simple way, with port 5555. It works after the TV has restarted with debugging on:

       adb connect 192.168.1.x:5555

   If that is refused, pair once. On the TV choose **Pair device with pairing code**. It shows an IP, a pairing port and a 6-digit code:

       adb pair 192.168.1.x:<pairing port>     # type the 6-digit code
       adb connect 192.168.1.x:<port shown on the main Wireless debugging screen>

6. Run `adb devices`. The TV must say `device`. If it says `unauthorized`, accept the "Allow debugging?" prompt on the TV.

The TV going to standby drops the connection. Run `adb connect` again.

## Close the debugging port (do this when finished)

While debugging is on, anyone on the Wi-Fi can try to connect to the TV on port 5555.
1. On the TV, go to Settings > System > Developer options. Turn **Wireless debugging** off and **USB debugging** off.
2. Restart the TV (hold the power button > Restart).
3. On the computer, run `adb kill-server`.

## Re-apply the debloat

Use this after a factory reset, or when a firmware update turned apps back on.

    ./apply.sh --dry-run        # shows what it would change
    ./apply.sh                  # does it

- It sets the animation and screensaver settings first. Then it switches off the apps in `lists/batch-*.txt` that are still on.
- It skips apps that are already off or not on the TV.
- It refuses any app on the protected list (see [`../AGENTS.md`](../AGENTS.md)).
- Batch 3 only runs once the custom Home is installed ([`../launcher/README.md`](../launcher/README.md)).
- After a factory reset, also use `./apply.sh --uninstall`. It removes the games and streaming apps listed in `changes/uninstalled-on-request.txt` if Google Play installed them again.
- After a factory reset the order is:
  1. Sign in on the TV.
  2. Connect.
  3. Run `./apply.sh`.
  4. Install the launcher.
  5. Run `./apply.sh` again (for batch 3).
  6. Close debugging.

## Undo everything

    ./restore.sh --dry-run
    ./restore.sh

This brings back every app that was switched off, the factory settings and the stock home screen, and removes the custom launcher. Then restart the TV. More in [`../RESTORE.md`](../RESTORE.md).

## Turn one app back on / off

    adb -s 192.168.1.x:5555 shell pm enable <package>                   # on
    adb -s 192.168.1.x:5555 shell pm disable-user --user 0 <package>    # off (never uninstall system apps)

Find a package name:
- `adb -s 192.168.1.x:5555 shell pm list packages | grep -i <word>`
- Or the table in [`../README.md`](../README.md).

## Switch off another app for good

1. Check it is safe. It must not be on the protected list in [`../AGENTS.md`](../AGENTS.md). Look it up in [`audit.md`](audit.md) or in cleanyourtv's `examples/thomson-43rt1055/`.
2. Switch it off with the command above. Then check:
   - Home still comes up.
   - Netflix, JioHotstar and YouTube still play.
   - `adb shell logcat -d | grep -E "FATAL|ANR"` shows nothing new.
3. If all is fine, add the package to a new `lists/batch-5-<what>.txt`, with a comment saying what it is and the date. Also add a row to the README table. Commit.

   `restore.sh` needs no change: it brings back anything that is off now and was not off at the factory.

## Remove a user-installed app

Use the TV: Settings > Apps > the app > Uninstall. Or with adb:

    adb -s 192.168.1.x:5555 shell pm uninstall <package>

Then add the package to `changes/uninstalled-on-request.txt` so `apply.sh --uninstall` knows about it. Reinstall from the Play Store if it is wanted back.

## Home screen changes

See [`../launcher/README.md`](../launcher/README.md):
- move tiles
- change the dock
- push a theme or wallpaper
- reinstall or rebuild the launcher

## Live TV

- **Live TV** (`com.realtek.tv`) is the TV's own app for the antenna/cable tuner and for HDMI and AV. Open it from **Inputs** at the top of Home.
- **LiveTV X** (`com.cltv.fast`) is an Anoki add-on of free channels with ads. It is switched off (batch 4).
  - It still takes about 31.5 MB of storage: a 31 MB update in user storage, plus 0.5 MB of data. The factory copy sits in the read-only system area and costs no free space.
  - To get the 31 MB back while keeping it off:

        adb -s 192.168.1.x:5555 shell pm uninstall-system-updates com.cltv.fast

    Not run on this TV yet, so check with `pm path com.cltv.fast` afterwards: it should point to `/product/app/FAST`. It stays
    disabled. To bring LiveTV X back, run `pm enable com.cltv.fast`; the Play Store may update it again.

## Remote, voice and Google Assistant

The remote works two ways:
- **Infrared:** most buttons work this way, so they always work.
- **Bluetooth:** the **Google Assistant button** (between Vol− and Vol+) needs this link, so voice only works when the remote is paired.

Check: Settings > Remotes & Accessories. The remote should be listed and **Connected**. If it is listed but not connected, the pairing is stale:
1. Select it, choose **Forget**.
2. Choose **Add accessory**. While the TV shows "Searching…", hold **Home first, then also Back**, together, for 5–7 seconds, until the remote's light blinks.
   Pressing Back first just closes the screen.
3. Pick the remote when it appears. Test: press the Assistant button and say "YouTube".

To watch what happens from the computer while pairing:

    adb -s 192.168.1.x:5555 logcat | grep -iE "gatt|bond|TV_Remote|CONNECTION_FAILED"

A connection that drops within a fraction of a second (`CONNECTION_FAILED_ESTABLISHMENT`) is the stale pairing. Forget and pair again.

Keep these on, because the remote's updates and voice rely on them: `com.realsil.ota`, `com.google.android.tv.dfuservice`, `com.google.android.tv.remote.service`, `com.google.android.katniss`.

## YouTube Music

On TVs, YouTube Music is a small app that hands off to the YouTube app's music section. A short grey screen while it loads is normal. If it stays grey:
1. Force stop both apps (Settings > Apps > YouTube Music / YouTube > Force stop).
2. Open YouTube Music again.

## See what is on the screen

    adb -s 192.168.1.x:5555 exec-out screencap -p > screen.png

DRM video (Netflix, JioHotstar…) shows as black in screenshots. That is normal and does not mean playback is broken.

## Speed check (optional)

cleanyourtv's `tools/bench.py` measures memory, CPU, cold start and key response. The earlier numbers are in [`bench/`](bench/) and the README "Results" table.
