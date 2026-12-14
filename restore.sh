#!/usr/bin/env bash
# Roll an Android TV back to its saved factory snapshot over adb.
# Usage: restore.sh [--dry-run] [<serial>]
set -euo pipefail

DRY=0
SERIAL_ARG=""
for a in "$@"; do
  case "$a" in
    --dry-run) DRY=1 ;;
    *) SERIAL_ARG="$a" ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BK="$SCRIPT_DIR/tv-backup"; [ -d "$BK" ] || BK="$SCRIPT_DIR/tv-backup-public"
CH="$SCRIPT_DIR/changes"
ADB="$(command -v adb || echo /opt/homebrew/bin/adb)"
NAME_RE='^[A-Za-z0-9._]+$'
LAUNCHER="com.google.android.tvlauncher"

# --- serial resolution -------------------------------------------------------
SERIAL="${SERIAL_ARG:-${TV_SERIAL:-}}"
if [ -z "$SERIAL" ]; then
  CANDS="$("$ADB" devices | tr -d '\r' | awk -F'\t' '$2=="device" && $1 ~ /^192\.168\./ {print $1}')"
  NC="$(printf '%s' "$CANDS" | grep -c . || true)"
  if [ "$NC" -eq 1 ]; then
    SERIAL="$CANDS"
  else
    echo "Found $NC candidate TVs (need exactly 1)." >&2
    echo "Connect with: adb connect <tv ip>:<port shown on the TV under Developer options > Wireless debugging>" >&2
    echo "Then re-run, or pass the serial: restore.sh [--dry-run] <ip:port>" >&2
    exit 2
  fi
fi
echo "Using TV: $SERIAL  (dry-run=$DRY)"

# --- helpers -----------------------------------------------------------------
# q: read-only query, always runs
q() { "$ADB" -s "$SERIAL" shell "$@" </dev/null | tr -d '\r'; }
# act: state-changing command; printed only in dry-run
act() {
  if [ "$DRY" -eq 1 ]; then
    echo "DRY: adb -s $SERIAL shell $*"
  else
    "$ADB" -s "$SERIAL" shell "$@" </dev/null
  fi
}

# select_to_enable <current-disabled-file> <snapshot-disabled-file>
# Prints package names disabled now that were NOT disabled in the snapshot.
select_to_enable() {
  { grep -vxFf "$2" "$1" || true; } | sed 's/^package://' | { grep -v '^$' || true; }
}

current_disabled() {
  if [ "$DRY" -eq 1 ] && [ -n "${RESTORE_FAKE_DISABLED_FILE:-}" ]; then
    tr -d '\r' < "$RESTORE_FAKE_DISABLED_FILE"
  else
    q pm list packages -d
  fi
}

TMP="$(mktemp -d)"
trap 'rm -rf "${TMP:?}"' EXIT
RC=0

# --- step 1: packages --------------------------------------------------------
echo "== Step 1: re-enable packages not disabled in the snapshot"
current_disabled | { grep '^package:' || true; } | sort > "$TMP/cur-dis.txt"
{ grep '^package:' "$BK/packages-disabled.txt" || true; } | sort > "$TMP/snap-dis.txt"
select_to_enable "$TMP/cur-dis.txt" "$TMP/snap-dis.txt" > "$TMP/to-enable.txt"
N=0
while IFS= read -r pkg; do
  if ! [[ "$pkg" =~ $NAME_RE ]]; then echo "skip invalid package name: $pkg" >&2; RC=1; continue; fi
  act pm enable "$pkg" || { echo "pm enable failed for $pkg" >&2; RC=1; }
  N=$((N + 1))
done < "$TMP/to-enable.txt"
echo "packages to enable: $N"

# --- step 2: settings --------------------------------------------------------
echo "== Step 2: settings"
if [ -f "$CH/settings-changed.txt" ]; then
  while read -r ns key _rest; do
    case "$ns" in ''|'#'*) continue ;; esac
    case "$ns" in global|secure|system) ;; *) echo "skip bad namespace: $ns" >&2; RC=1; continue ;; esac
    if ! [[ "$key" =~ ^[A-Za-z0-9._:-]+$ ]]; then echo "skip bad key: $key" >&2; RC=1; continue; fi
    snap="$BK/settings-$ns.txt"
    if val="$(awk -F= -v k="$key" '$1==k {sub(/^[^=]*=/, ""); print; f=1; exit} END {exit !f}' "$snap")"; then
      val="${val//\'/\'\\\'\'}"
      echo "current $ns/$key = $(q settings get "$ns" "$key")"
      act settings put "$ns" "$key" "'$val'" || RC=1
    else
      echo "current $ns/$key = $(q settings get "$ns" "$key")"
      act settings delete "$ns" "$key" || RC=1
    fi
  done < "$CH/settings-changed.txt"
else
  echo "note: $CH/settings-changed.txt not found; skipping settings step"
fi

# --- step 3: home + sideloads ------------------------------------------------
echo "== Step 3: stock home + sideloaded apps"
if [ -f "$CH/installed-by-us.txt" ] && grep -qv -e '^[[:space:]]*$' -e '^[[:space:]]*#' "$CH/installed-by-us.txt"; then
  act pm enable "$LAUNCHER"
  act cmd package set-home-activity "$LAUNCHER/.MainActivity"
  home="$(q cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME || true)"
  if printf '%s\n' "$home" | grep -q "$LAUNCHER"; then
    echo "stock launcher resolves as home"
  elif [ "$DRY" -eq 1 ]; then
    echo "note (dry-run): stock launcher does not resolve yet; would be checked after the commands above"
  else
    echo "ABORT: stock launcher does not resolve as home; not uninstalling anything" >&2
    exit 1
  fi
  q pm list packages -3 | sed 's/^package://' > "$TMP/third.txt"
  while IFS= read -r pkg; do
    case "$pkg" in ''|'#'*) continue ;; esac
    if ! [[ "$pkg" =~ $NAME_RE ]]; then echo "skip invalid package name: $pkg" >&2; RC=1; continue; fi
    if grep -qxF -- "$pkg" "$TMP/third.txt"; then
      act pm uninstall "$pkg" || RC=1
    else
      echo "refuse: $pkg is not a third-party package" >&2
    fi
  done < "$CH/installed-by-us.txt"
else
  echo "note: no installed-by-us.txt entries; skipping"
fi

# --- step 4: verify ----------------------------------------------------------
echo "== Step 4: verify"
if [ "$DRY" -eq 1 ]; then
  echo "DRY: sleep 15"
  echo "DRY: adb -s $SERIAL shell sync"
else
  sleep 15
  "$ADB" -s "$SERIAL" shell sync
fi
q pm list packages -d | { grep '^package:' || true; } | sort > "$TMP/final-dis.txt"
echo "disabled packages now:"
cat "$TMP/final-dis.txt"
if cmp -s "$TMP/final-dis.txt" "$TMP/snap-dis.txt"; then
  echo "PASS: disabled set equals the snapshot"
else
  echo "FAIL: disabled set differs from the snapshot"
  RC=1
fi
[ "$DRY" -eq 1 ] || echo "reboot the TV once to finish"
exit "$RC"
