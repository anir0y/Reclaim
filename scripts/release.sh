#!/bin/bash
# Tags the current VERSION and publishes a GitHub release with the DMG attached.
# Usage: scripts/release.sh   (bump VERSION and CHANGELOG.md first)
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION=$(cat VERSION)
[ -z "$(git status --porcelain)" ] || { echo "Commit your changes first."; exit 1; }
[ -f "$HOME/.config/reclaim/update-key" ] || { echo "No release key in ~/.config/reclaim/update-key; installed copies couldn't update."; exit 1; }
swift test
scripts/make-dmg.sh
NOTES=$(awk "/^## \\[$VERSION\\]/{f=1;next} /^## /{f=0} f" CHANGELOG.md)
git tag -a "v$VERSION" -m "Reclaim $VERSION"
git push origin HEAD "v$VERSION"
gh release create "v$VERSION" "dist/Reclaim-$VERSION.dmg" "dist/Reclaim-$VERSION.dmg.sha256" "dist/Reclaim-$VERSION.dmg.sig" \
  --title "Reclaim $VERSION" --notes "$NOTES"
