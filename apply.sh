#!/usr/bin/env bash
# Apply this repo's debloat to the Thomson TV over adb: the settings in lists/settings.txt, then
# `pm disable-user --user 0` for every package in lists/batch-*.txt. Safe to run again (already-disabled
# and missing packages are skipped), e.g. after a firmware update or a factory reset.
# Undo with restore.sh.
#
# Usage: apply.sh [--dry-run] [--uninstall] [<ip:port>]
#   --dry-run    print what would change, change nothing
#   --uninstall  also uninstall the third-party apps in changes/uninstalled-on-request.txt if present
#
# Batch 3 (stock-home feed) is applied only when the cleanyourtv launcher (com.gathin.tvhome) is Home.
# The stock home itself (com.google.android.tvlauncher) is never disabled here: the launcher installer
# does that once the new Home works (see launcher/README.md).
set -euo pipefail

DRY=0; UNINSTALL=0; SERIAL_ARG=""
for a in "$@"; do
  case "$a" in
    --dry-run) DRY=1 ;;
    --uninstall) UNINSTALL=1 ;;
    -h|--help) sed -n '2,14p' "$0"; exit 0 ;;
    -*) echo "unknown option: $a" >&2; exit 2 ;;
    *) SERIAL_ARG="$a" ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LISTS="$SCRIPT_DIR/lists"
CH="$SCRIPT_DIR/changes"
ADB="$(command -v adb || echo /opt/homebrew/bin/adb)"
NAME_RE='^[A-Za-z0-9._]+$'
NEW_HOME="com.gathin.tvhome"

# Never disabled by this script, whatever a list says (see AGENTS.md for why).
PROTECTED_RE='^(com\.google\.android\.gms|com\.google\.android\.gsf|com\.android\.vending|com\.google\.android\.apps\.mediashell|com\.netflix\.(ninja|tokenmanager)|com\.google\.android\.tv\.remote\.service|com\.google\.android\.katniss|com\.realtek\..*|com\.android\.providers\..*|com\.google\.android\.tvlauncher|com\.gathin\.tvhome|android|com\.android\.systemui|com\.android\.tv\.settings|com\.realsil\.ota|com\.google\.android\.tv\.dfuservice)$'
# Except these two Realtek packages: shop demo mode (batch 1c) and the stock home's partner rows (batch 3).
PROTECTED_EXCEPT='^com\.realtek\.(retailmode|leanbacklauncher\.partnercustomizer)$'

# --- pick the TV -------------------------------------------------------------
SERIAL="${SERIAL_ARG:-${TV_SERIAL:-}}"
if [ -z "$SERIAL" ]; then
  CANDS="$("$ADB" devices | tr -d '\r' | awk -F'\t' 'NR>1 && $2=="device" {print $1}')"
  NC="$(printf '%s' "$CANDS" | grep -c . || true)"
  if [ "$NC" -eq 1 ]; then
    SERIAL="$CANDS"
  else
    echo "Found $NC connected devices (need exactly 1)." >&2
    echo "Connect first: adb connect <tv ip>:<port>  (docs/GUIDE.md, 'Connect a computer to the TV')" >&2
    echo "Or pass it: apply.sh [--dry-run] <ip:port>" >&2
    exit 2
  fi
fi
echo "Using TV: $SERIAL  (dry-run=$DRY, uninstall=$UNINSTALL)"

q() { "$ADB" -s "$SERIAL" shell "$@" </dev/null | tr -d '\r'; }
act() {
  if [ "$DRY" -eq 1 ]; then echo "DRY: adb -s $SERIAL shell $*"; else "$ADB" -s "$SERIAL" shell "$@" </dev/null; fi
}

MODEL="$(q getprop ro.product.model)"
case "$MODEL" in
  *SPPL*) ;;
  *) echo "warning: this TV reports model '$MODEL', not the Thomson 'SPPL 2K ANDROID TV' these lists were made for." >&2
     echo "Read docs/audit.md before using them on another set. Continuing only in dry-run." >&2
     DRY=1 ;;
esac

TMP="$(mktemp -d)"
trap 'rm -rf "${TMP:?}"' EXIT
RC=0
q pm list packages | sed 's/^package://' | sort > "$TMP/all.txt"
q pm list packages -d | sed 's/^package://' | sort > "$TMP/disabled.txt"
q pm list packages -3 | sed 's/^package://' | sort > "$TMP/third.txt"

# --- step 1: settings (before batch 2, which disables the Ambient screensaver) ---
echo "== Step 1: settings"
while read -r ns key val; do
  case "$ns" in ''|'#'*) continue ;; esac
  case "$ns" in global|secure|system) ;; *) echo "skip bad namespace: $ns" >&2; RC=1; continue ;; esac
  [[ "$key" =~ ^[A-Za-z0-9._:-]+$ ]] || { echo "skip bad key: $key" >&2; RC=1; continue; }
  [[ "$val" =~ ^[A-Za-z0-9._/:-]+$ ]] || { echo "skip bad value for $key: $val" >&2; RC=1; continue; }
  cur="$(q settings get "$ns" "$key")"
  if [ "$cur" = "$val" ]; then echo "ok    $ns/$key = $val"; else echo "set   $ns/$key: $cur -> $val"; act settings put "$ns" "$key" "$val" || RC=1; fi
done < "$LISTS/settings.txt"

# --- step 2: disable packages ------------------------------------------------
HOME_NOW="$(q cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME | tail -n 1)"
echo "== Step 2: disable packages (Home is: $HOME_NOW)"
for f in "$LISTS"/batch-*.txt; do
  name="$(basename "$f" .txt)"
  if [[ "$name" == batch-3-* ]] && [[ "$HOME_NOW" != "$NEW_HOME"/* ]]; then
    echo "-- $name: skipped, $NEW_HOME is not Home yet (install the launcher first: launcher/README.md)"
    continue
  fi
  echo "-- $name"
  sed -e 's/#.*//' -e 's/[[:space:]]//g' "$f" | { grep -v '^$' || true; } > "$TMP/list.txt"
  while IFS= read -r pkg; do
    if ! [[ "$pkg" =~ $NAME_RE ]]; then echo "skip invalid name: $pkg" >&2; RC=1; continue; fi
    if [[ "$pkg" =~ $PROTECTED_RE ]] && ! [[ "$pkg" =~ $PROTECTED_EXCEPT ]]; then
      echo "REFUSE $pkg: on the protected list (AGENTS.md)" >&2; RC=1; continue
    fi
    if ! grep -qxF -- "$pkg" "$TMP/all.txt"; then echo "skip  $pkg (not on this TV)"; continue; fi
    if grep -qxF -- "$pkg" "$TMP/disabled.txt"; then echo "ok    $pkg (already off)"; continue; fi
    echo "off   $pkg"
    act pm disable-user --user 0 "$pkg" >/dev/null || { echo "disable failed: $pkg" >&2; RC=1; }
  done < "$TMP/list.txt"
done

# --- step 3: optional uninstalls ---------------------------------------------
if [ "$UNINSTALL" -eq 1 ]; then
  echo "== Step 3: uninstall apps from changes/uninstalled-on-request.txt"
  sed -e 's/#.*//' -e 's/[[:space:]]//g' "$CH/uninstalled-on-request.txt" | { grep -v '^$' || true; } > "$TMP/un.txt"
  while IFS= read -r pkg; do
    [[ "$pkg" =~ $NAME_RE ]] || { echo "skip invalid name: $pkg" >&2; RC=1; continue; }
    if grep -qxF -- "$pkg" "$TMP/third.txt"; then echo "remove $pkg"; act pm uninstall "$pkg" || RC=1
    elif grep -qxF -- "$pkg" "$TMP/all.txt"; then echo "skip  $pkg (system app; this script only removes user-installed apps)"
    else echo "ok    $pkg (not installed)"; fi
  done < "$TMP/un.txt"
fi

echo "== Done (exit $RC). Check Home, then open Netflix, JioHotstar and YouTube once."
[ "$DRY" -eq 1 ] || echo "Then close debugging when finished: docs/GUIDE.md, 'Close the debugging port'."
exit "$RC"
