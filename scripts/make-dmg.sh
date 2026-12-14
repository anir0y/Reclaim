#!/bin/bash
# Builds Reclaim.app and packages it as dist/Reclaim-<version>.dmg with a drag-to-Applications layout.
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION=$(cat VERSION)
[ "${SKIP_BUILD:-0}" = 1 ] || scripts/build.sh
STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
cp -R Reclaim.app "$STAGE/"
ln -s /Applications "$STAGE/Applications"
mkdir -p dist
DMG="dist/Reclaim-$VERSION.dmg"
rm -f "$DMG"
hdiutil create -volname "Reclaim $VERSION" -srcfolder "$STAGE" -fs HFS+ -format ULFO -ov "$DMG" >/dev/null
codesign --force -s - "$DMG"
(cd dist && shasum -a 256 "Reclaim-$VERSION.dmg" | tee "Reclaim-$VERSION.dmg.sha256")
if [ -f "$HOME/.config/reclaim/update-key" ]; then
  swift scripts/update-key.swift sign "$DMG" > "$DMG.sig"
  echo "Signed $DMG for the updater"
fi
echo "Made $(pwd)/$DMG"
