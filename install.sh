#!/usr/bin/env bash
# ON Token Switch — macOS installer that skips the Gatekeeper prompt.
#
#   curl -fsSL https://raw.githubusercontent.com/priaculun/ontoken-switch-releases/main/install.sh | bash
#
# Why this exists: a browser download is quarantined by macOS, so the first launch
# needs System Settings -> Privacy & Security -> Open Anyway. curl does not set the
# quarantine attribute, so an app installed this way opens with no dialog at all.
# The download is verified against the release's SHA256SUMS before anything is
# replaced, and the previous installation is kept until the new one is in place.
set -euo pipefail

REPO="priaculun/ontoken-switch-releases"
APP_NAME="ON Token Switch"
TMP="$(mktemp -d)"
MOUNTED=""
STAGED=""
OLD=""
TARGET=""

die() { printf 'error: %s\n' "$*" >&2; exit 1; }
say() { printf '  %s\n' "$*"; }

unmount() {
  if [[ -n "$MOUNTED" ]]; then
    if /usr/bin/hdiutil detach "$MOUNTED" -quiet 2>/dev/null; then
      MOUNTED=""
      return 0
    fi
    return 1
  fi
  return 0
}

# Put a moved-aside app back when the swap did not finish (interrupt, kill, error).
restore_previous() {
  if [[ -n "$OLD" && -e "$OLD" && -n "$TARGET" && ! -e "$TARGET" ]]; then
    /bin/mv "$OLD" "$TARGET" 2>/dev/null || true
  fi
}

cleanup() {
  restore_previous
  if [[ -n "$STAGED" && -e "$STAGED" ]]; then /bin/rm -rf "$STAGED" 2>/dev/null || true; fi
  if ! unmount; then
    printf '  warning: %s is still mounted; eject it in Finder\n' "$MOUNTED" >&2
  fi
  /bin/rm -rf "$TMP" 2>/dev/null || true
  return 0
}
trap cleanup EXIT
trap 'exit 130' INT TERM HUP

[[ "$(uname -s)" == "Darwin" ]] || die "this installer is for macOS; on Linux use the .deb or .AppImage"
case "$(uname -m)" in arm64|x86_64) ;; *) die "unsupported architecture: $(uname -m)";; esac

dest="/Applications"
if [[ ! -w "$dest" ]]; then dest="$HOME/Applications"; mkdir -p "$dest"; fi
TARGET="$dest/$APP_NAME.app"
old="$dest/.$APP_NAME.app.previous"
staged="$dest/.$APP_NAME.app.incoming"

# Finish what an interrupted earlier run left behind, before any network or mount:
# that run may have been killed with the app sitting only at the hidden path.
if [[ -e "$old" ]]; then
  if [[ -e "$TARGET" ]]; then
    /bin/rm -rf "$old" 2>/dev/null || true
  else
    say "restoring the installation an earlier run left aside"
    /bin/mv "$old" "$TARGET" || die "cannot restore $TARGET; the app is at $old"
  fi
fi

say "looking up the latest release"
# An API error, a rate limit or a hiccup must say so, not die silently inside $().
response="$(curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" 2>/dev/null || true)"
tag="$(printf '%s' "$response" | /usr/bin/grep -m1 '"tag_name"' | /usr/bin/sed -E 's/.*"tag_name": *"([^"]+)".*/\1/' || true)"
[[ -n "$tag" ]] || die "cannot read the latest release of $REPO; check your connection and try again"
[[ "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+([.-][0-9A-Za-z.]+)?$ ]] || die "unexpected release tag from the API: '$tag'"
version="${tag#v}"
dmg="ON.Token.Switch_${version}_universal.dmg"
base="https://github.com/$REPO/releases/download/$tag"

say "downloading ON Token Switch $version"
curl -fsSL "$base/SHA256SUMS" -o "$TMP/SHA256SUMS" || die "cannot download SHA256SUMS"
curl -fsSL "$base/$dmg" -o "$TMP/$dmg" || die "cannot download $dmg"

expected="$(/usr/bin/awk -v f="$dmg" '$2 == f { print $1 }' "$TMP/SHA256SUMS")"
[[ -n "$expected" ]] || die "SHA256SUMS has no entry for $dmg"
actual="$(/usr/bin/shasum -a 256 "$TMP/$dmg" | /usr/bin/awk '{ print $1 }')"
[[ "$expected" == "$actual" ]] || die "checksum mismatch for $dmg (expected $expected, got $actual)"
say "checksum ok"

mnt="$TMP/mnt"
mkdir -p "$mnt"
/usr/bin/hdiutil attach -nobrowse -readonly -mountpoint "$mnt" "$TMP/$dmg" >/dev/null || die "cannot mount $dmg"
MOUNTED="$mnt"
src="$mnt/$APP_NAME.app"
[[ -d "$src" ]] || die "$APP_NAME.app is not inside $dmg"

if /usr/bin/pgrep -qx "ontoken-switch"; then
  say "quitting the running app"
  /usr/bin/osascript -e "tell application \"$APP_NAME\" to quit" >/dev/null 2>&1 || true
  for _ in $(seq 1 20); do /usr/bin/pgrep -qx "ontoken-switch" || break; sleep 0.5; done
  /usr/bin/pgrep -qx "ontoken-switch" && die "$APP_NAME is still running; quit it and run this again"
fi

# Copy beside the target first, so a failure leaves the working app untouched.
STAGED="$staged"
/bin/rm -rf "$STAGED"
/usr/bin/ditto "$src" "$STAGED" || die "cannot copy the app to $dest; nothing was changed"
/usr/bin/xattr -dr com.apple.quarantine "$STAGED" 2>/dev/null || true

/usr/bin/pgrep -qx "ontoken-switch" && die "$APP_NAME started again; quit it and run this again"

if [[ -e "$TARGET" ]]; then
  /bin/rm -rf "$old"
  OLD="$old"                       # set before the move, so the trap can restore it
  /bin/mv "$TARGET" "$OLD" || { OLD=""; die "cannot move the existing app aside; nothing was changed"; }
fi

if /bin/mv "$STAGED" "$TARGET"; then
  STAGED=""
  if [[ -n "$OLD" ]]; then
    /bin/rm -rf "$OLD" 2>/dev/null || true
    OLD=""
  fi
else
  if [[ -n "$OLD" ]]; then
    if /bin/mv "$OLD" "$TARGET"; then
      OLD=""
      die "cannot install to $TARGET; the previous installation was put back"
    fi
    die "cannot install to $TARGET; the previous installation is at $OLD"
  fi
  die "cannot install to $TARGET"
fi

for _ in 1 2 3; do unmount && break; sleep 1; done
if [[ -n "$MOUNTED" ]]; then
  /usr/bin/open "$TARGET"
  die "the app is installed at $TARGET, but $MOUNTED could not be unmounted; eject it in Finder"
fi

/usr/bin/open "$TARGET"
say "installed to $TARGET"
say "done — ON Token Switch $version is running"
