#!/usr/bin/env bash
set -euo pipefail

MODE="${1:-run}"
APP_NAME="Perch"
BUNDLE_ID="dev.tarun.perch"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_BUNDLE="$ROOT_DIR/dist/$APP_NAME.app"
APP_CONTENTS="$APP_BUNDLE/Contents"
APP_BINARY="$APP_CONTENTS/MacOS/$APP_NAME"

case "$MODE" in
  run|--debug|--logs|--telemetry|--verify|--build) ;;
  *) echo "Usage: $0 [--debug|--logs|--telemetry|--verify|--build]" >&2; exit 2 ;;
esac

cd "$ROOT_DIR"
SWIFT_STATE="$ROOT_DIR/.build/perch-tools"
mkdir -p "$SWIFT_STATE"
export CLANG_MODULE_CACHE_PATH="$SWIFT_STATE/modules"
export SWIFTPM_MODULECACHE_OVERRIDE="$CLANG_MODULE_CACHE_PATH"
SWIFT_OPTIONS=(--cache-path "$SWIFT_STATE/cache" --config-path "$SWIFT_STATE/config"
               --security-path "$SWIFT_STATE/security" --manifest-cache local)
BUILD_LOG="$SWIFT_STATE/build.log"
SWIFT_TARGET="$(uname -m)-apple-macosx14.0"
SWIFT_COMPILER=(xcrun swiftc -module-cache-path "$CLANG_MODULE_CACHE_PATH" -target "$SWIFT_TARGET")
CLT_BRIDGING="/Library/Developer/CommandLineTools/usr/include/swift"

build_direct() {
  BUILD_BINARY="$SWIFT_STATE/$APP_NAME"
  "${SWIFT_COMPILER[@]}" -module-name "$APP_NAME" -swift-version 5 \
    -parse-as-library -whole-module-optimization -g Sources/Perch/*/*.swift -o "$BUILD_BINARY"
}

if [[ "$(xcode-select -p)" == /Library/Developer/CommandLineTools &&
      -f "$CLT_BRIDGING/module.modulemap" && -f "$CLT_BRIDGING/bridging.modulemap" ]] &&
   diff -I '^// Copyright' "$CLT_BRIDGING/module.modulemap" "$CLT_BRIDGING/bridging.modulemap" >/dev/null; then
  # Some CLT installations retain two identical SwiftBridging declarations.
  # Hide the obsolete copy from this compiler invocation using a local overlay.
  OVERLAY="$SWIFT_STATE/bridging.json"
  : > "$SWIFT_STATE/empty.modulemap"
  cat > "$OVERLAY" <<'VFS'
{"version":0,"overlay-relative":true,"use-external-names":false,"roots":[{"type":"file","name":"/Library/Developer/CommandLineTools/usr/include/swift/module.modulemap","external-contents":"empty.modulemap"}]}
VFS
  SWIFT_COMPILER+=(-vfsoverlay "$OVERLAY" -Xcc -ivfsoverlay -Xcc "$OVERLAY")
  echo "Building with swiftc and a local SwiftBridging compatibility overlay."
  build_direct
elif swift build "${SWIFT_OPTIONS[@]}" >"$BUILD_LOG" 2>&1; then
  cat "$BUILD_LOG"
  BUILD_BINARY="$(swift build "${SWIFT_OPTIONS[@]}" --show-bin-path)/$APP_NAME"
elif grep -q 'Invalid manifest' "$BUILD_LOG" &&
     grep -Eq 'PackageDescription.*allocating_init|sandbox_apply: Operation not permitted' "$BUILD_LOG"; then
  echo "SwiftPM could not load its manifest runtime. Building the dependency-free app with swiftc."
  build_direct
else
  cat "$BUILD_LOG" >&2
  exit 1
fi

if [[ "$MODE" != --build ]]; then
  /usr/bin/pkill -f "^$APP_BINARY$" 2>/dev/null || true
fi

mkdir -p "$APP_CONTENTS/MacOS" "$APP_CONTENTS/Resources"
rm -f "$APP_BINARY"
cp "$BUILD_BINARY" "$APP_BINARY"
cp "$ROOT_DIR/LICENSE" "$APP_CONTENTS/Resources/LICENSE"
rm -f "$APP_CONTENTS/Resources/Perch.icns"
ICON_SOURCE="$ROOT_DIR/Resources/Perch.png"
ICON_BUILD="$(mktemp -d)"
trap 'rm -rf "$ICON_BUILD"' EXIT
/usr/bin/sips -Z 512 "$ICON_SOURCE" --out "$ICON_BUILD/Perch.png" >/dev/null
/usr/bin/sips -s format icns "$ICON_BUILD/Perch.png" --out "$APP_CONTENTS/Resources/Perch-Bird.icns" >/dev/null
cat > "$APP_CONTENTS/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "https://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>$APP_NAME</string>
    <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
    <key>CFBundleName</key><string>$APP_NAME</string>
    <key>CFBundleDisplayName</key><string>$APP_NAME</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.1</string>
    <key>CFBundleVersion</key><string>3</string>
    <key>CFBundleIconFile</key><string>Perch-Bird.icns</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSPrincipalClass</key><string>NSApplication</string>
</dict>
</plist>
PLIST
/usr/bin/codesign --force --sign - "$APP_BUNDLE"

/usr/bin/plutil -lint "$APP_CONTENTS/Info.plist" >/dev/null
/usr/bin/codesign --verify --strict "$APP_BUNDLE"

open_app() { /usr/bin/open -n "$APP_BUNDLE"; }
case "$MODE" in
  run) open_app ;;
  --debug) lldb -- "$APP_BINARY" ;;
  --logs) open_app; /usr/bin/log stream --info --style compact --predicate "process == \"$APP_NAME\"" ;;
  --telemetry) open_app; /usr/bin/log stream --info --style compact --predicate "subsystem == \"$BUNDLE_ID\"" ;;
  --verify)
    open_app
    sleep 1
    /usr/bin/pgrep -f "^$APP_BINARY$"
    ;;
  --build) ;;
esac
