#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
APP_NAME="SpotifyBar"
BUILD_DIR="$PROJECT_DIR/.build/release"
APP_BUNDLE="$PROJECT_DIR/$APP_NAME.app"

echo "Building $APP_NAME..."
cd "$PROJECT_DIR"
swift build -c release

echo "Creating app bundle..."
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

cp "$BUILD_DIR/$APP_NAME" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
cp "$PROJECT_DIR/resources/Info.plist" "$APP_BUNDLE/Contents/Info.plist"

echo "Codesigning app bundle..."
codesign --force --deep --sign - "$APP_BUNDLE"

echo "Removing quarantine attribute..."
xattr -cr "$APP_BUNDLE"

echo "Done! App bundle created at: $APP_BUNDLE"
echo "Run with: open $APP_BUNDLE"
