#!/usr/bin/env bash
#
# Regenerates the app icon PNG from code (scripts/icon/main.swift + the app's TunaShape).
#
# Usage:
#   scripts/make_icon.sh            # writes GuitarTuna/Assets.xcassets/AppIcon.appiconset/AppIcon.png
#   scripts/make_icon.sh out.png    # writes to a custom path
set -e

root="$(cd "$(dirname "$0")/.." && pwd)"
output="${1:-$root/GuitarTuna/Assets.xcassets/AppIcon.appiconset/AppIcon.png}"
tool="$(mktemp -d)/make_icon"

swiftc -o "$tool" "$root/scripts/icon/main.swift" "$root/GuitarTuna/Shared/TunaShape.swift"
"$tool" "$output"
rm -rf "$(dirname "$tool")"
