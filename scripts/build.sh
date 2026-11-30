#!/usr/bin/env bash
set -euo pipefail

# Build Jagannatha Hora.app and Jagannatha Hora.dmg for macOS.
# Usage:
#   ./scripts/build.sh ["/path/to/Jagannatha Hora"]

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
JHORA_SRC="${1:-/Users/rgs/Documents/Jhora/Jagannatha Hora}"
BUILD_DIR="$ROOT_DIR/build"
DIST_DIR="$ROOT_DIR/dist"
APP_NAME="Jagannatha Hora.app"
APP_PATH="$BUILD_DIR/$APP_NAME"
DMG_PATH="$DIST_DIR/Jagannatha Hora.dmg"

WINE_URL="https://github.com/Gcenx/macOS_Wine_builds/releases/download/11.21/wine-devel-11.21-macos-x64.tar.xz"
WINE_TAR="$BUILD_DIR/wine-macos-x64.tar.xz"
WINE_UNPACK="$BUILD_DIR/wine_unpack"

if [[ ! -f "$JHORA_SRC/bin/jhora.exe" ]]; then
  echo "Error: jhora.exe not found at '$JHORA_SRC/bin/jhora.exe'" >&2
  echo "Pass the path to your Jagannatha Hora Windows directory as the first argument." >&2
  exit 1
fi

mkdir -p "$BUILD_DIR" "$DIST_DIR"

echo "==> Compiling universal launcher binary (arm64 + x86_64)..."
swiftc -O -target arm64-apple-macosx13.0 "$ROOT_DIR/src/JagannathaHora.swift" -o "$BUILD_DIR/JagannathaHora-arm64"
swiftc -O -target x86_64-apple-macosx13.0 "$ROOT_DIR/src/JagannathaHora.swift" -o "$BUILD_DIR/JagannathaHora-x86_64"
lipo -create "$BUILD_DIR/JagannathaHora-arm64" "$BUILD_DIR/JagannathaHora-x86_64" -output "$BUILD_DIR/JagannathaHora"

echo "==> Generating AppIcon.icns..."
swift "$ROOT_DIR/src/make_icon.swift" "$BUILD_DIR/AppIcon1024.png"
rm -rf "$BUILD_DIR/AppIcon.iconset"
mkdir -p "$BUILD_DIR/AppIcon.iconset"
for sz in 16 32 128 256 512; do
  sips -z "$sz" "$sz" "$BUILD_DIR/AppIcon1024.png" --out "$BUILD_DIR/AppIcon.iconset/icon_${sz}x${sz}.png" >/dev/null
  sz2=$((sz * 2))
  sips -z "$sz2" "$sz2" "$BUILD_DIR/AppIcon1024.png" --out "$BUILD_DIR/AppIcon.iconset/icon_${sz}x${sz}@2x.png" >/dev/null
done
iconutil -c icns "$BUILD_DIR/AppIcon.iconset" -o "$BUILD_DIR/AppIcon.icns"

if [[ ! -d "$WINE_UNPACK/Wine Devel.app" ]]; then
  if [[ ! -f "$WINE_TAR" ]]; then
    echo "==> Downloading Wine 11.21 macOS runtime..."
    curl -L -o "$WINE_TAR" "$WINE_URL"
  fi
  echo "==> Unpacking Wine runtime..."
  mkdir -p "$WINE_UNPACK"
  tar -xf "$WINE_TAR" -C "$WINE_UNPACK"
  xattr -cr "$WINE_UNPACK"
fi

echo "==> Assembling $APP_NAME..."
rm -rf "$APP_PATH"
mkdir -p "$APP_PATH/Contents/MacOS" "$APP_PATH/Contents/Resources/jhora"

cp "$BUILD_DIR/JagannathaHora" "$APP_PATH/Contents/MacOS/JagannathaHora"
chmod +x "$APP_PATH/Contents/MacOS/JagannathaHora"
printf 'APPL????' > "$APP_PATH/Contents/PkgInfo"
cp "$ROOT_DIR/src/Info.plist" "$APP_PATH/Contents/Info.plist"
cp "$BUILD_DIR/AppIcon.icns" "$APP_PATH/Contents/Resources/AppIcon.icns"

ditto "$WINE_UNPACK/Wine Devel.app/Contents/Resources/wine" "$APP_PATH/Contents/Resources/wine"

# Remove large unused Wine addons (Gecko HTML engine, .NET Mono, GStreamer media)
rm -rf \
  "$APP_PATH/Contents/Resources/wine/share/wine/gecko" \
  "$APP_PATH/Contents/Resources/wine/share/wine/mono" \
  "$APP_PATH/Contents/Resources/wine/lib/GStreamer.framework" \
  "$APP_PATH/Contents/Resources/wine/lib/wine/x86_64-windows/winegstreamer.dll" \
  "$APP_PATH/Contents/Resources/wine/lib/wine/i386-windows/winegstreamer.dll" \
  "$APP_PATH/Contents/Resources/wine/lib/wine/x86_64-unix/winegstreamer.so"

cp -R "$JHORA_SRC/bin" "$APP_PATH/Contents/Resources/jhora/bin"
cp -R "$JHORA_SRC/data" "$APP_PATH/Contents/Resources/jhora/data"
cp -R "$JHORA_SRC/jhcore" "$APP_PATH/Contents/Resources/jhora/jhcore"

xattr -cr "$APP_PATH"
codesign --force --deep --sign - "$APP_PATH"
codesign --verify --verbose=2 "$APP_PATH"

echo "==> Packaging DMG..."
DMG_STAGE="$BUILD_DIR/dmg_root"
rm -rf "$DMG_STAGE" "$DMG_PATH"
mkdir -p "$DMG_STAGE"
ditto "$APP_PATH" "$DMG_STAGE/$APP_NAME"
ln -s /Applications "$DMG_STAGE/Applications"
cp "$ROOT_DIR/README.md" "$DMG_STAGE/How to Install.md"
xattr -cr "$DMG_STAGE/$APP_NAME"

hdiutil create -volname "Jagannatha Hora" -srcfolder "$DMG_STAGE" -ov -format ULFO "$DMG_PATH"
hdiutil verify "$DMG_PATH"

echo "==> Done: $DMG_PATH"
ls -lh "$DMG_PATH"
