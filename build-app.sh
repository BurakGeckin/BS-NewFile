#!/usr/bin/env zsh
set -euo pipefail

ROOT_DIR="${0:A:h}"
DERIVED_DIR="$ROOT_DIR/dist/DerivedData"
OUT_DIR="$ROOT_DIR/dist"
APP_NAME="BS New File.app"

echo "==> Derleniyor / Building BS: New File v1.0 (Universal Release)..."
mkdir -p "$OUT_DIR"

xcodebuild \
  -project "$ROOT_DIR/BSNewFile.xcodeproj" \
  -scheme "BS New File" \
  -configuration Release \
  -derivedDataPath "$DERIVED_DIR" \
  ARCHS="arm64 x86_64" \
  ONLY_ACTIVE_ARCH=NO \
  build

rm -rf "$OUT_DIR/$APP_NAME"
cp -R "$DERIVED_DIR/Build/Products/Release/$APP_NAME" "$OUT_DIR/$APP_NAME"

# Ad-hoc sign nested FinderSync extension and host app cleanly for local & open-source distribution
codesign --force --sign - --entitlements "$ROOT_DIR/FinderExtension/FinderExtension.entitlements" \
  "$OUT_DIR/$APP_NAME/Contents/PlugIns/FinderExtension.appex"
codesign --force --sign - "$OUT_DIR/$APP_NAME"

echo "==> Tamamlandı / Built: $OUT_DIR/$APP_NAME"
