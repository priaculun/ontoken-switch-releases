#!/usr/bin/env bash
# ON Token Switch — macOS installer that skips the Gatekeeper prompt.
#
#   curl -fsSL https://raw.githubusercontent.com/priaculun/ontoken-switch-releases/main/install.sh | bash
#
# Why this exists: a browser download is quarantined by macOS, so the first launch
# needs System Settings -> Privacy & Security -> Open Anyway. curl does not set the
# quarantine attribute, so an app installed this way opens with no dialog at all.
# It verifies the download against the release's SHA256SUMS before installing.
set -euo pipefail

REPO="priaculun/ontoken-switch-releases"
APP_NAME="ON Token Switch"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

die() { printf 'error: %s\n' "$*" >&2; exit 1; }
say() { printf '  %s\n' "$*"; }

[[ "$(uname -s)" == "Darwin" ]] || die "this installer is for macOS; on Linux use the .deb or .AppImage"
case "$(uname -m)" in arm64|x86_64) ;; *) die "unsupported architecture: $(uname -m)";; esac

say "looking up the latest release"
tag="$(curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" \
  | /usr/bin/grep -m1 '"tag_name"' \
  | /usr/bin/sed -E 's/.*"tag_name": *"([^"]+)".*/\1/')"
[[ -n "$tag" ]] || die "cannot read the latest release of $REPO"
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
src="$mnt/$APP_NAME.app"
if [[ ! -d "$src" ]]; then
  /usr/bin/hdiutil detach "$mnt" -quiet || true
  die "$APP_NAME.app is not inside $dmg"
fi

dest="/Applications"
[[ -w "$dest" ]] || { dest="$HOME/Applications"; mkdir -p "$dest"; }
target="$dest/$APP_NAME.app"

if /usr/bin/pgrep -qx "ontoken-switch"; then
  say "quitting the running app"
  /usr/bin/osascript -e "tell application \"$APP_NAME\" to quit" >/dev/null 2>&1 || true
  sleep 2
fi

[[ -e "$target" ]] && /bin/rm -rf "$target"
/usr/bin/ditto "$src" "$target" || { /usr/bin/hdiutil detach "$mnt" -quiet || true; die "cannot copy the app to $dest"; }
/usr/bin/hdiutil detach "$mnt" -quiet || true

# curl does not quarantine, but drop anything that was inherited anyway: this is
# the whole point of the script, so the app opens with no Gatekeeper dialog.
/usr/bin/xattr -dr com.apple.quarantine "$target" 2>/dev/null || true

/usr/bin/open "$target"
say "installed to $target"
say "done — ON Token Switch $version is running"
