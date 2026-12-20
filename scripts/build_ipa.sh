#!/usr/bin/env bash
# Builds an unsigned Release .ipa for sideloading with AltStore (or similar).
# AltStore re-signs the app with the installing user's Apple ID, so no
# signing identity is needed here.
#
# Usage:
#   scripts/build_ipa.sh [output-dir]
#
# Examples:
#   scripts/build_ipa.sh             # writes build/ipa/GuitarTuna-<version>.ipa
#   scripts/build_ipa.sh ~/Desktop   # writes ~/Desktop/GuitarTuna-<version>.ipa
#
# Requires Xcode and XcodeGen (brew install xcodegen).
set -e

cd "$(dirname "$0")/.."
OUT_DIR="${1:-build/ipa}"
WORK=build/ipa-work

xcodegen generate --quiet
rm -rf "$WORK"
xcodebuild \
    -project GuitarTuna.xcodeproj \
    -scheme GuitarTuna \
    -configuration Release \
    -destination 'generic/platform=iOS' \
    -derivedDataPath "$WORK/derived" \
    CODE_SIGNING_ALLOWED=NO \
    CODE_SIGNING_REQUIRED=NO \
    CODE_SIGN_IDENTITY="" \
    build -quiet

APP="$WORK/derived/Build/Products/Release-iphoneos/GuitarTuna.app"
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$APP/Info.plist")

mkdir -p "$WORK/Payload" "$OUT_DIR"
cp -R "$APP" "$WORK/Payload/"
IPA="$(cd "$OUT_DIR" && pwd)/GuitarTuna-$VERSION.ipa"
rm -f "$IPA"
(cd "$WORK" && zip -qry "$IPA" Payload)

echo "$IPA"
