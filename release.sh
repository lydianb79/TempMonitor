#!/bin/bash
# Publishes the built apps as a GitHub release.
#   bash release.sh            -> releases the version in Resources/Info.plist
# Before running it: bash build.sh --release (signs and notarizes), then commit and push.
# Needs the GitHub CLI: brew install gh && gh auth login
set -euo pipefail
cd "$(dirname "$0")"

VERSION="$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)"
REPO="lydianb79/TempMonitor"
OUT="dist/release"

command -v gh >/dev/null || { echo "Install the GitHub CLI first: brew install gh && gh auth login" >&2; exit 1; }

for arch in arm64 x86_64; do
    app="dist/$arch/TempMonitor.app"
    built="$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")"
    [ "$built" = "$VERSION" ] || { echo "$app is version $built, not $VERSION. Run: bash build.sh --release" >&2; exit 1; }
    xcrun stapler validate -q "$app" || { echo "$app is not notarized. Run: bash build.sh --release" >&2; exit 1; }
done

mkdir -p "$OUT"
ARM="$OUT/TempMonitor-$VERSION-AppleSilicon-arm64.zip"
X86="$OUT/TempMonitor-$VERSION-Intel-x86_64.zip"
cp dist/TempMonitor-arm64.zip "$ARM"
cp dist/TempMonitor-x86_64.zip "$X86"

NOTES="$OUT/notes-$VERSION.md"
cat > "$NOTES" <<EOF
Native macOS app (SwiftUI + Metal) that shows and monitors CPU and GPU temperature, CPU and memory usage.

| Your Mac | File |
|---|---|
| Apple Silicon (M1–M4) | \`$(basename "$ARM")\` |
| Intel | \`$(basename "$X86")\` |

Unzip it and drag **TempMonitor.app** to Applications (macOS 12 or later).
The app is signed with a Developer ID and notarized by Apple.

### Features
- Live CPU and GPU ring gauges, session min/max, a sparkline and a per-sensor grid
- CPU usage (overall and per core) and memory usage
- Animated Metal fire background and a menu bar readout
- History recording with CSV export (⌘S) and graph export as PNG (⇧⌘S) or PDF
- Optional auto-save of the CSV and graph when quitting

### SHA-256
\`\`\`
$(cd "$OUT" && shasum -a 256 "$(basename "$ARM")" "$(basename "$X86")")
\`\`\`
EOF

gh release create "v$VERSION" "$ARM" "$X86" \
    --repo "$REPO" --target "$(git rev-parse HEAD)" \
    --title "TempMonitor $VERSION" --notes-file "$NOTES"
