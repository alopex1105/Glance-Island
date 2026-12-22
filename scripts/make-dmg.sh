#!/bin/bash
#
# make-dmg.sh: turn the notarized "Glance Island.app" that Xcode exports into the release download,
# Glance-Island.dmg. It builds the disk image with an Applications shortcut, signs it with your Developer ID,
# has Apple notarize it, staples the ticket, checks it the way Gatekeeper will, and writes its SHA-256.
#
# Usage (on a Mac, from the repository folder):
#   bash scripts/make-dmg.sh "/path/to/Glance Island.app"
#
# Before the first run, save your notarization credentials once (docs/RELEASING.md, step 0):
#   xcrun notarytool store-credentials glance-island-notary --apple-id "<Apple ID>" --team-id <Team ID>
#
# Optional environment variables:
#   NOTARY_PROFILE  the keychain profile saved by store-credentials (default: glance-island-notary)
#   SIGN_IDENTITY   the certificate that signs the .dmg (default: the Developer ID that signed the app)
#   OUTPUT_DIR      where Glance-Island.dmg goes (default: build/release in this repository)
#
# macOS ships bash 3.2, so this sticks to what it supports.

set -euo pipefail

APP_NAME="Glance Island"
BUNDLE_ID="com.gavyn.glanceisland"
VOLUME_NAME="Glance Island"
# Fixed on purpose: https://github.com/alopex1105/Glance-Island/releases/latest/download/Glance-Island.dmg only keeps
# working if every release attaches a file with exactly this name.
DMG_NAME="Glance-Island.dmg"
# The original Glance author's Team IDs (project and target level), which the Xcode project still carries until
# you choose your own team.
UPSTREAM_TEAM_IDS="M5YR53CQW2 99KWT739F7"

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
NOTARY_PROFILE="${NOTARY_PROFILE:-glance-island-notary}"
OUTPUT_DIR="${OUTPUT_DIR:-$REPO_ROOT/build/release}"

step() { printf '\n==> %s\n' "$*"; }
fail() { printf '\nError: %s\n' "$*" >&2; exit 1; }
# One string field of notarytool's JSON output, read with plutil, or by pattern if plutil can't.
json_field() {
    plutil -extract "$1" raw -o - "$2" 2>/dev/null ||
        sed -n "s/.*\"$1\" *: *\"\([^\"]*\)\".*/\1/p" "$2" | head -n 1
}

[ "$(uname)" = "Darwin" ] || fail "Run this on a Mac."
[ $# -eq 1 ] || fail "Usage: bash scripts/make-dmg.sh \"/path/to/$APP_NAME.app\""
APP="${1%/}"
[ -d "$APP" ] || fail "Can't find \"$APP\"."
[ "${APP##*.}" = "app" ] || fail "\"$APP\" isn't an .app bundle."

# ---------------------------------------------------------------------------------------------------------------
step "Checking the exported app"

PLIST="$APP/Contents/Info.plist"
bundle_id="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$PLIST")"
version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$PLIST")"
build="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$PLIST")"
[ "$bundle_id" = "$BUNDLE_ID" ] || fail "The app's bundle ID is $bundle_id, expected $BUNDLE_ID."
[ ! -e "$APP/Contents/Frameworks/Sparkle.framework" ] ||
    fail "Sparkle.framework is still inside the app. Build from a checkout without the Sparkle package."

codesign --verify --deep --strict --verbose=2 "$APP" || fail "The app's code signature doesn't verify."
signature="$(codesign --display --verbose=2 "$APP" 2>&1)"
authority="$(printf '%s\n' "$signature" | sed -n 's/^Authority=//p' | head -n 1)"
team_id="$(printf '%s\n' "$signature" | sed -n 's/^TeamIdentifier=//p' | head -n 1)"
case "$authority" in
    "Developer ID Application:"*) ;;
    *) fail "The app is signed by \"$authority\", not a Developer ID Application certificate. Export it from Xcode's Organizer with Direct Distribution." ;;
esac
for upstream in $UPSTREAM_TEAM_IDS; do
    [ "$team_id" != "$upstream" ] ||
        fail "The app is signed with Team ID $team_id, which belongs to the original Glance author. Choose your own team in Xcode first (docs/RELEASING.md, step 0-3)."
done
xcrun stapler validate "$APP" >/dev/null ||
    fail "The app has no notarization ticket stapled. Export it from Xcode's Organizer once Direct Distribution has finished notarizing it."
app_check="$(spctl -a -t exec -vv "$APP" 2>&1)" || fail "Gatekeeper rejects the app: $app_check"

echo "Glance Island $version (build $build), signed by $authority, notarized."

SIGN_IDENTITY="${SIGN_IDENTITY:-$authority}"
security find-identity -v -p codesigning | grep -F "\"$SIGN_IDENTITY\"" >/dev/null ||
    fail "\"$SIGN_IDENTITY\" isn't in your keychain, so the disk image can't be signed. Xcode may have signed the app with a cloud-managed certificate: create a Developer ID Application certificate on this Mac (docs/RELEASING.md, step 0-1)."

step "Checking the notarization credentials \"$NOTARY_PROFILE\""
xcrun notarytool history --keychain-profile "$NOTARY_PROFILE" >/dev/null ||
    fail "Can't use the keychain profile \"$NOTARY_PROFILE\". Save it with: xcrun notarytool store-credentials $NOTARY_PROFILE --apple-id \"<Apple ID>\" --team-id $team_id"

# ---------------------------------------------------------------------------------------------------------------
mkdir -p "$OUTPUT_DIR"
DMG="$OUTPUT_DIR/$DMG_NAME"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/glance-island-dmg.XXXXXX")"
MOUNT=""
cleanup() {
    if [ -n "$MOUNT" ]; then hdiutil detach "$MOUNT" -quiet -force || true; fi
    rm -rf "$WORK"
}
trap cleanup EXIT

step "Building $DMG_NAME with an Applications shortcut"
STAGE="$WORK/stage"
mkdir -p "$STAGE"
ditto "$APP" "$STAGE/$APP_NAME.app"
ln -s /Applications "$STAGE/Applications"
rm -f "$DMG" "$DMG.sha256"
hdiutil create -volname "$VOLUME_NAME" -srcfolder "$STAGE" -fs HFS+ \
    -format UDZO -imagekey zlib-level=9 "$DMG" >/dev/null

step "Signing the disk image as $SIGN_IDENTITY"
codesign --force --sign "$SIGN_IDENTITY" --timestamp "$DMG"
codesign --verify --strict --verbose=2 "$DMG"

step "Sending it to Apple for notarization (usually a few minutes, with no output until it's done)"
NOTARY_JSON="$WORK/notary.json"
xcrun notarytool submit "$DMG" --keychain-profile "$NOTARY_PROFILE" --wait --output-format json \
    >"$NOTARY_JSON" || true
notary_status="$(json_field status "$NOTARY_JSON" || true)"
submission_id="$(json_field id "$NOTARY_JSON" || true)"
echo "Submission ${submission_id:-(none)}: ${notary_status:-no status}"
if [ "$notary_status" != "Accepted" ]; then
    cat "$NOTARY_JSON" >&2 || true
    if [ -n "$submission_id" ]; then
        echo "Apple's log for this submission:" >&2
        xcrun notarytool log "$submission_id" --keychain-profile "$NOTARY_PROFILE" >&2 || true
    fi
    fail "Apple didn't accept the disk image (status: ${notary_status:-unknown}). The log above says why."
fi

step "Stapling the notarization ticket to the disk image"
xcrun stapler staple "$DMG"
xcrun stapler validate "$DMG"

# ---------------------------------------------------------------------------------------------------------------
step "Checking it the way Gatekeeper will"
dmg_check="$(spctl -a -t open --context context:primary-signature -vv "$DMG" 2>&1)" ||
    fail "Gatekeeper rejects the disk image: $dmg_check"
echo "$dmg_check"
case "$dmg_check" in
    *Notarized*) ;;
    *) fail "Gatekeeper accepts the disk image but doesn't report it as notarized." ;;
esac

MOUNT="$WORK/mount"
mkdir -p "$MOUNT"
hdiutil attach "$DMG" -nobrowse -readonly -noautoopen -mountpoint "$MOUNT" -quiet
[ -L "$MOUNT/Applications" ] || fail "The Applications shortcut is missing from the disk image."
mounted_check="$(spctl -a -t exec -vv "$MOUNT/$APP_NAME.app" 2>&1)" ||
    fail "Gatekeeper rejects the app inside the disk image: $mounted_check"
echo "$mounted_check"
hdiutil detach "$MOUNT" -quiet
MOUNT=""

step "Writing the SHA-256 checksum"
(cd "$OUTPUT_DIR" && shasum -a 256 "$DMG_NAME" >"$DMG_NAME.sha256")
sha256="$(cut -d ' ' -f 1 "$DMG.sha256")"

cat <<EOF

Done.
  Disk image: $DMG
  Checksum:   $DMG.sha256
  SHA-256:    $sha256
  Version:    $version (build $build)  ->  tag the GitHub release v$version
  Team ID:    $team_id

Attach $DMG_NAME (keep this exact file name) and $DMG_NAME.sha256 to the GitHub release v$version,
and don't mark it as a pre-release. See docs/RELEASING.md, step 5.
EOF
