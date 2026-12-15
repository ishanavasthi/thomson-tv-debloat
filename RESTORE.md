# Rolling back the TV

## Undo everything
Run the script from this folder. The TV must have Wireless debugging on.

    ./restore.sh --dry-run     (shows what it would do, changes nothing)
    ./restore.sh               (does it)

If more than one TV is found, or none, it tells you how to connect and stops.
You can also pass the TV address: `./restore.sh 192.168.1.x:PORT`
(the port changes after the TV restarts; see Developer options > Wireless debugging).

What it does, in order:
1. Re-enables every app that is disabled now but was NOT disabled in the snapshot.
   `com.android.tv` was disabled at the factory, so it stays disabled.
2. Puts back any setting listed in `changes/settings-changed.txt` (from the snapshot
   value, or deletes it if the snapshot had none). Skipped if that file is missing.
3. If `changes/installed-by-us.txt` lists apps we installed (the cleanyourtv launcher,
   `com.gathin.tvhome`): switches the home screen back to the stock launcher first, checks it
   works, then removes only those apps.
4. Waits 15 seconds, then prints the disabled list and PASS or FAIL against the snapshot.

When it finishes, reboot the TV once.

A full run plans: re-enable 18 packages (the 17 in `lists/` plus the stock launcher; the last dry-run, before batch 4 added
`com.cltv.fast`, listed 17), including `com.google.android.tvlauncher`,
`com.google.android.tvrecommendations` and `com.realtek.leanbacklauncher.partnercustomizer`,
put the 4 settings back, set the stock Home, then uninstall `com.gathin.tvhome`.

## Removing the custom launcher
Automatic: `restore.sh` does it (step 3). If you need to do it by hand:

    adb -s 192.168.1.x:PORT shell pm enable com.google.android.tvlauncher
    adb -s 192.168.1.x:PORT shell cmd package set-home-activity com.google.android.tvlauncher/.MainActivity

Then uninstall the launcher on the TV: Settings > Apps > the launcher (`com.gathin.tvhome`) > Uninstall.

## Re-enable one app by hand
    adb -s 192.168.1.x:PORT shell pm enable <package.name>

## What the script does not undo
- Eight user-installed apps were uninstalled on the owner's request: BombSquad, Red Ball 4, Chess, Google TV / Play Movies (`com.google.android.videos`), Proton VPN, MX Player, ZEE5 and SonyLIV. The script cannot bring them back; reinstall them from the Play Store on the TV. See `changes/uninstalled-on-request.txt`.
- The home screen's tile order (set on the TV) is lost with the launcher.
- The data and cache of the disabled Ambient screensaver (`com.google.android.backdrop`) were cleared with `pm clear`; the script never clears data and cannot undo that.
- `com.realsil.ota` and `com.google.android.tv.dfuservice` were re-enabled on 2026-12-15 (the TV has a paired Bluetooth remote), so they are no longer disabled and need no restoring.
- It never disables or removes stock apps.

## Last resort
On the TV: Settings > Device Preferences > Reset. This wipes accounts and apps.
The factory values the script uses are in `tv-backup-public/` (the full raw snapshot, `tv-backup/`, stays on the owner's computer and is not in the repo).

## Redo the changes later
`./apply.sh` puts the debloat back; [`launcher/README.md`](launcher/README.md) reinstalls the home screen.

Status: `restore.sh` has been dry-run against the TV but not yet run for real; the last dry-run predates batch 4, so run `--dry-run` first.
