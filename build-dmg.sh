#!/usr/bin/env zsh
set -euo pipefail

ROOT_DIR="${0:A:h}"
OUT_DIR="$ROOT_DIR/dist"
APP_NAME="BS New File.app"
DMG_NAME="BS-NewFile-1.0.dmg"
STAGE_DIR="$OUT_DIR/dmg-root"

"$ROOT_DIR/build-app.sh"

echo "==> DMG kurulum paketi hazırlanıyor / Packaging $DMG_NAME..."
rm -rf "$STAGE_DIR" "$OUT_DIR/$DMG_NAME"
mkdir -p "$STAGE_DIR"

cp -R "$OUT_DIR/$APP_NAME" "$STAGE_DIR/$APP_NAME"
ln -s /Applications "$STAGE_DIR/Applications"

hdiutil create \
  -volname "BS New File 1.0" \
  -srcfolder "$STAGE_DIR" \
  -ov \
  -format UDZO \
  "$OUT_DIR/$DMG_NAME"

rm -rf "$STAGE_DIR"
echo "==> Dağıtıma hazır DMG / Ready DMG: $OUT_DIR/$DMG_NAME"
