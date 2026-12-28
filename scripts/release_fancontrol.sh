#!/usr/bin/env bash

set -euo pipefail

PROJECT="FanControl"
SCHEME="FanControl"
NOTARY_PROFILE="AC_NOTARY"
TEAM_ID="8FQUA2F388"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
source "$SCRIPT_DIR/developer-id-signing.sh"
select_g2_identity
CLOUD_CONTAINER="iCloud.dev.topscrech.FanControl"

if ! xcodebuild -version >/dev/null 2>&1; then
    echo "xcodebuild is unavailable"
    echo "The active developer directory is likely set to Command Line Tools instead of full Xcode"
    echo "Fix it with:"
    echo "  sudo xcode-select -s /Applications/Xcode.app/Contents/Developer"
    exit 1
fi

if ! command -v create-dmg >/dev/null 2>&1; then
    echo "create-dmg is unavailable"
    echo "Install it from https://github.com/sindresorhus/create-dmg"
    exit 1
fi

cd "$PROJECT_DIR"

ARCH="$HOME/Downloads/$PROJECT.xcarchive"
APP="$HOME/Downloads/$PROJECT.app"
VERSION="$(xcodebuild -project "./$PROJECT.xcodeproj" -scheme "$SCHEME" -configuration Release -showBuildSettings 2>/dev/null | awk -F " = " '/MARKETING_VERSION/ && !found { print $2; found = 1 }')"
ZIP="$HOME/Downloads/$PROJECT-$VERSION.zip"
DMG="$HOME/Downloads/$PROJECT-$VERSION.dmg"
DMG_TITLE="$PROJECT $VERSION"

if [ -z "$VERSION" ]; then
    echo "Could not determine MARKETING_VERSION"
    exit 1
fi

if [ "${#DMG_TITLE}" -gt 27 ]; then
    DMG_TITLE="$PROJECT"
fi

echo "Project: $PROJECT_DIR"

WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/${PROJECT}Release.XXXXXX")"
cleanup() {
    rm -rf "$WORK_DIR"
}
trap cleanup EXIT
DMG_OUTPUT_DIR="$WORK_DIR/dmg"
EXPORT_DIR="$WORK_DIR/export"
EXPORT_OPTIONS="$WORK_DIR/ExportOptions.plist"
EXPORTED_ENTITLEMENTS="$WORK_DIR/ExportedEntitlements.plist"
mkdir -p "$DMG_OUTPUT_DIR"

cat > "$EXPORT_OPTIONS" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>developer-id</string>
    <key>signingStyle</key>
    <string>automatic</string>
    <key>teamID</key>
    <string>$TEAM_ID</string>
    <key>iCloudContainerEnvironment</key>
    <string>Production</string>
</dict>
</plist>
EOF

verify_cloud_entitlements() {
    local entitlements="$1"
    if [ "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.developer.icloud-container-identifiers:0' "$entitlements")" != "$CLOUD_CONTAINER" ] ||
        [ "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.developer.icloud-services:0' "$entitlements")" != "CloudKit" ] ||
        [ "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.developer.icloud-container-environment' "$entitlements")" != "Production" ]; then
        echo "Missing or unexpected production CloudKit entitlements"
        exit 1
    fi
}

submit_and_wait() {
    local file="$1"
    local label="$2"
    local submission
    local submission_id
    local result
    local status

    echo
    echo "Submitting $label for notarization..."
    submission="$(xcrun notarytool submit "$file" \
        --keychain-profile "$NOTARY_PROFILE" \
        --no-wait \
        --output-format json)"
    echo "$submission"

    submission_id="$(printf "%s" "$submission" | plutil -extract id raw -o - -- -)"

    echo
    echo "Waiting for $label notarization..."
    if ! result="$(xcrun notarytool wait "$submission_id" \
        --keychain-profile "$NOTARY_PROFILE" \
        --timeout 30m \
        --output-format json)"; then
        echo "$result"
        echo "Notarization wait failed or timed out for $label: $submission_id"
        xcrun notarytool log "$submission_id" --keychain-profile "$NOTARY_PROFILE" || true
        exit 1
    fi
    echo "$result"

    status="$(printf "%s" "$result" | plutil -extract status raw -o - -- -)"
    if [ "$status" != "Accepted" ]; then
        echo
        echo "$label notarization failed"
        xcrun notarytool log "$submission_id" --keychain-profile "$NOTARY_PROFILE"
        exit 1
    fi
}

rm -rf "$ARCH" "$APP"
rm -f "$ZIP" "$DMG"

xcrun notarytool history --keychain-profile "$NOTARY_PROFILE" >/dev/null

xcodebuild \
    -project "./$PROJECT.xcodeproj" \
    -scheme "$SCHEME" \
    -configuration Release \
    -destination "generic/platform=macOS" \
    archive \
    -archivePath "$ARCH"

# A generic archive cannot be exported with Developer ID signing
if ! archive_app="$(/usr/libexec/PlistBuddy -c 'Print :ApplicationProperties:ApplicationPath' "$ARCH/Info.plist")" ||
    [ "$archive_app" != "Applications/$PROJECT.app" ]; then
    echo "Archive is not a distributable $PROJECT app archive"
    echo "Set SKIP_INSTALL=YES for FanControlHelper and fan, then rebuild"
    exit 1
fi

xcodebuild -exportArchive \
    -archivePath "$ARCH" \
    -exportPath "$EXPORT_DIR" \
    -exportOptionsPlist "$EXPORT_OPTIONS" \
    -allowProvisioningUpdates

ditto "$EXPORT_DIR/$PROJECT.app" "$APP"

# Use Xcode's resolved distribution entitlements, not the source plist with build variables
codesign --display --xml --entitlements "$EXPORTED_ENTITLEMENTS" "$APP"
verify_cloud_entitlements "$EXPORTED_ENTITLEMENTS"
if [ ! -f "$APP/Contents/embedded.provisionprofile" ]; then
    echo "Missing Developer ID provisioning profile for CloudKit"
    exit 1
fi

xattr -cr "$APP"

codesign --force --timestamp --options runtime --sign "$IDENTITY" "$APP/Contents/Resources/iSMC"
codesign --force --timestamp --options runtime --sign "$IDENTITY" "$APP/Contents/Library/PrivilegedHelperTools/iSMC"
codesign --force --timestamp --options runtime --sign "$IDENTITY" --identifier "dev.topscrech.FanControl.helper" "$APP/Contents/Library/PrivilegedHelperTools/FanControlHelper"
codesign --force --timestamp --options runtime --sign "$IDENTITY" --identifier "dev.topscrech.FanControl.fan" "$APP/Contents/MacOS/fan"
codesign --force --timestamp --options runtime --sign "$IDENTITY" \
    --entitlements "$EXPORTED_ENTITLEMENTS" "$APP"

for signed_path in \
    "$APP/Contents/Resources/iSMC" \
    "$APP/Contents/Library/PrivilegedHelperTools/iSMC" \
    "$APP/Contents/Library/PrivilegedHelperTools/FanControlHelper" \
    "$APP/Contents/MacOS/fan" \
    "$APP"; do
    verify_g2_signature "$signed_path"
done
codesign --display --xml --entitlements "$WORK_DIR/FinalEntitlements.plist" "$APP"
verify_cloud_entitlements "$WORK_DIR/FinalEntitlements.plist"

ditto -c -k --keepParent "$APP" "$ZIP"
submit_and_wait "$ZIP" "zip"
xcrun stapler staple "$APP"
xcrun stapler validate "$APP"
spctl -a -vv "$APP"
syspolicy_check distribution "$APP"

# Recreate the downloadable ZIP so it contains the stapled app
rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"
ditto -x -k "$ZIP" "$WORK_DIR/zip-check"
verify_g2_signature "$WORK_DIR/zip-check/$PROJECT.app"
xcrun stapler validate "$WORK_DIR/zip-check/$PROJECT.app"

create-dmg \
    --overwrite \
    --identity="$IDENTITY" \
    --dmg-title="$DMG_TITLE" \
    "$APP" \
    "$DMG_OUTPUT_DIR"

CREATED_DMG="$(find "$DMG_OUTPUT_DIR" -maxdepth 1 -type f -name '*.dmg' | head -n 1)"

if [ -z "$CREATED_DMG" ]; then
    echo "create-dmg did not produce a DMG"
    exit 1
fi

mv "$CREATED_DMG" "$DMG"

codesign --force --timestamp --sign "$IDENTITY" "$DMG"
verify_g2_signature "$DMG" no

submit_and_wait "$DMG" "dmg"

echo
echo "Stapling dmg..."
xcrun stapler staple "$DMG"

echo
echo "Validating dmg..."
xcrun stapler validate "$DMG"
spctl --assess --type open --context context:primary-signature --verbose=2 "$DMG"

rm -rf "$ARCH"
rm -rf "$APP"

echo
echo "Zip: $ZIP"
echo "DMG: $DMG"
echo "Deleted: $APP"
