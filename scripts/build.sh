#!/bin/bash
# Builds Reclaim.app (menu bar + window app) with the `reclaim` CLI inside it.
# Universal (Apple silicon + Intel). Set ARCHS="arm64" for a faster local build.
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION=$(cat VERSION)
BUILD=$(git rev-list --count HEAD 2>/dev/null || echo 1)

# Command Line Tools without Xcode can ship an SDK where @State is a macro, but not the compiler
# plugin that expands it. Build against the newest installed SDK that doesn't need the plugin.
DEV=$(xcode-select -p 2>/dev/null || true)
if [ -z "${SDKROOT:-}" ] && [ "${DEV##*/}" = CommandLineTools ] &&
   ! ls "$DEV"/usr/lib/swift/host/plugins/libSwiftUIMacros* >/dev/null 2>&1; then
  needs_macro() { grep -qs StateMacro "$1"/System/Library/Frameworks/SwiftUI{,Core}.framework/Modules/*.swiftmodule/*.swiftinterface; }
  if needs_macro "$(xcrun --show-sdk-path)"; then
    for sdk in $(ls -d "$DEV"/SDKs/MacOSX[0-9]*.sdk | sort -Vr); do
      if ! needs_macro "$sdk"; then export SDKROOT="$sdk"; break; fi
    done
    [ -n "${SDKROOT:-}" ] || { echo "The installed macOS SDK needs Xcode to build SwiftUI. Install Xcode and try again."; exit 1; }
    echo "No SwiftUI macro plugin in the Command Line Tools; building with $SDKROOT"
  fi
fi

ARCH_FLAGS=()
for a in ${ARCHS:-arm64 x86_64}; do ARCH_FLAGS+=(--arch "$a"); done
swift build -c release "${ARCH_FLAGS[@]}"
BIN=$(swift build -c release "${ARCH_FLAGS[@]}" --show-bin-path)

mkdir -p .build/Reclaim.iconset
swiftc -target "$(uname -m)-apple-macos14.0" Sources/ReclaimApp/Design/Mark.swift Tools/Icon.swift -o .build/icon-renderer
.build/icon-renderer
iconutil -c icns .build/Reclaim.iconset -o .build/Reclaim.icns

APP=Reclaim.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN/ReclaimApp" "$APP/Contents/MacOS/Reclaim"
cp "$BIN/reclaim" "$APP/Contents/Resources/reclaim"
cp .build/Reclaim.icns "$APP/Contents/Resources/"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIconFile</key><string>Reclaim.icns</string>
  <key>CFBundleName</key><string>Reclaim</string>
  <key>CFBundleDisplayName</key><string>Reclaim</string>
  <key>CFBundleIdentifier</key><string>local.reclaim</string>
  <key>CFBundleExecutable</key><string>Reclaim</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$BUILD</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>CFBundleDocumentTypes</key><array><dict>
    <key>CFBundleTypeName</key><string>Item</string>
    <key>CFBundleTypeRole</key><string>Viewer</string>
    <key>LSHandlerRank</key><string>None</string>
    <key>LSItemContentTypes</key><array><string>public.item</string><string>public.folder</string><string>com.apple.application-bundle</string></array>
  </dict></array>
  <key>NSServices</key><array>
    <dict>
      <key>NSMenuItem</key><dict><key>default</key><string>Review with Reclaim</string></dict>
      <key>NSMessage</key><string>reviewFiles</string>
      <key>NSSendFileTypes</key><array><string>public.item</string></array>
      <key>NSRequiredContext</key><dict/>
    </dict>
    <dict>
      <key>NSMenuItem</key><dict><key>default</key><string>Uninstall with Reclaim</string></dict>
      <key>NSMessage</key><string>uninstallApp</string>
      <key>NSSendFileTypes</key><array><string>com.apple.application-bundle</string></array>
      <key>NSRequiredContext</key><dict/>
    </dict>
  </array>
  <key>NSHumanReadableCopyright</key><string>© $(date +%Y) Animesh Roy (@anir0y). GPL-3.0.</string>
</dict></plist>
PLIST

# Stable designated requirement, so macOS keeps privacy permissions across rebuilds.
codesign --force --deep -s - -r='designated => identifier "local.reclaim"' "$APP"
echo "Built $(pwd)/$APP"
