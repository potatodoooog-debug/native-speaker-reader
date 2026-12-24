#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="MurMur Reader"
LEGACY_APP_NAME="Native Speaker Reader"
EXECUTABLE_NAME="NativeSpeakerApp"
BUNDLE_ID="com.elriclee.NativeSpeakerReader"
VERSION="0.48.0"
BUILD_NUMBER="${NSR_BUILD_NUMBER:-48}"
CONFIGURATION="${NSR_CONFIGURATION:-release}"
DIST_DIR="$ROOT_DIR/dist"
APP_DIR="$DIST_DIR/$APP_NAME.app"
STAGE_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/nsr-package.XXXXXX")"
chmod 700 "$STAGE_ROOT"
trap 'rm -rf "$STAGE_ROOT"' EXIT

STAGE_APP_DIR="$STAGE_ROOT/$APP_NAME.app"
CONTENTS_DIR="$STAGE_APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
ICONSET_DIR="$STAGE_ROOT/NativeSpeakerReader.iconset"
ICON_PNG="$STAGE_ROOT/NativeSpeakerReader-1024.png"
ICON_FILE="$RESOURCES_DIR/NativeSpeakerReader.icns"

clean_bundle_xattrs() {
  local target="${1:-$APP_DIR}"
  xattr -cr "$target" 2>/dev/null || true
  xattr -d com.apple.FinderInfo "$target" 2>/dev/null || true
  xattr -d 'com.apple.fileprovider.fpfs#P' "$target" 2>/dev/null || true
}

remove_legacy_desktop_launcher() {
  local legacy_launcher="$HOME/Desktop/$LEGACY_APP_NAME"
  local legacy_target="$DIST_DIR/$LEGACY_APP_NAME.app"

  if [[ -L "$legacy_launcher" && "$(readlink "$legacy_launcher")" == "$legacy_target" ]]; then
    rm -f "$legacy_launcher"
  fi
}

resolve_codesign_identity() {
  if [[ -n "${NSR_CODESIGN_IDENTITY+x}" && -n "${NSR_CODESIGN_IDENTITY}" ]]; then
    local explicit="$NSR_CODESIGN_IDENTITY"
    if [[ "$explicit" == "-" ]]; then
      printf '%s\t%s\t%s' "-" "ad-hoc" "adhoc"
    elif [[ "$explicit" == *"Developer ID Application:"* || "$explicit" == *"Apple Development:"* ]]; then
      printf '%s\t%s\t%s' "$explicit" "$explicit" "apple-developer"
    else
      printf '%s\t%s\t%s' "$explicit" "$explicit" "local-signer"
    fi
    return
  fi

  local output
  output="$(/usr/bin/security find-identity -v -p codesigning 2>/dev/null || true)"
  local resolved
  resolved="$(python3 - "$output" <<'PY'
import re
import sys

text = sys.argv[1]
pattern = re.compile(r'^\s*\d+\)\s+([0-9A-Fa-f]{40})\s+"([^"]+)"', re.MULTILINE)

dev_id = None
apple_dev = None
local_signer = None

for match in pattern.finditer(text):
    sha1, name = match.group(1).upper(), match.group(2)
    if "Developer ID Application:" in name and dev_id is None:
        dev_id = (sha1, name, "apple-developer")
    elif "Apple Development:" in name and apple_dev is None:
        apple_dev = (sha1, name, "apple-developer")
    elif "MurMur Reader Local Signer" in name and local_signer is None:
        local_signer = (sha1, name, "local-signer")

chosen = dev_id or apple_dev or local_signer
if chosen:
    print(f"{chosen[0]}\t{chosen[1]}\t{chosen[2]}")
else:
    print("-\tad-hoc\tadhoc")
PY
)"
  printf '%s' "$resolved"
}

SIGNING_SELECTION="$(resolve_codesign_identity)"
IFS=$'\t' read -r CODESIGN_IDENTITY CODESIGN_DISPLAY_NAME SIGNING_MODE <<< "$SIGNING_SELECTION"

echo "Building $EXECUTABLE_NAME ($CONFIGURATION)..."
swift build -c "$CONFIGURATION" --product "$EXECUTABLE_NAME"

BUILD_PRODUCTS_DIR="$(swift build -c "$CONFIGURATION" --show-bin-path)"
EXECUTABLE_PATH="$BUILD_PRODUCTS_DIR/$EXECUTABLE_NAME"

if [[ ! -x "$EXECUTABLE_PATH" ]]; then
  echo "Executable not found: $EXECUTABLE_PATH" >&2
  exit 1
fi

remove_legacy_desktop_launcher
mkdir -p "$DIST_DIR" "$MACOS_DIR" "$RESOURCES_DIR" "$ICONSET_DIR"
rm -rf "$DIST_DIR/$LEGACY_APP_NAME.app" "$DIST_DIR/NativeSpeakerReader.iconset" "$DIST_DIR/NativeSpeakerReader-1024.png"

cp "$EXECUTABLE_PATH" "$MACOS_DIR/$EXECUTABLE_NAME"
chmod +x "$MACOS_DIR/$EXECUTABLE_NAME"

cat > "$CONTENTS_DIR/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>en</string>
  <key>CFBundleDisplayName</key>
  <string>$APP_NAME</string>
  <key>CFBundleExecutable</key>
  <string>$EXECUTABLE_NAME</string>
  <key>CFBundleIconFile</key>
  <string>NativeSpeakerReader</string>
  <key>CFBundleIdentifier</key>
  <string>$BUNDLE_ID</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>$APP_NAME</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>$VERSION</string>
  <key>CFBundleVersion</key>
  <string>$BUILD_NUMBER</string>
  <key>LSMinimumSystemVersion</key>
  <string>14.0</string>
  <key>LSApplicationCategoryType</key>
  <string>public.app-category.education</string>
  <key>NSHighResolutionCapable</key>
  <true/>
  <key>NSRCodeSigningMode</key>
  <string>$SIGNING_MODE</string>
</dict>
</plist>
PLIST

python3 - "$ICON_PNG" <<'PY'
import math
import struct
import sys
import zlib

path = sys.argv[1]
size = 1024

def chunk(kind, payload):
    return struct.pack(">I", len(payload)) + kind + payload + struct.pack(">I", zlib.crc32(kind + payload) & 0xFFFFFFFF)

def mix(a, b, t):
    return tuple(round(a[i] * (1 - t) + b[i] * t) for i in range(3))

top = (21, 44, 58)
bottom = (15, 118, 110)
accent = (246, 200, 98)
cream = (248, 250, 252)
shadow = (8, 19, 26)
rows = []
corner = 210
cx, cy = size / 2, size / 2

for y in range(size):
    row = bytearray([0])
    for x in range(size):
        dx = min(x, size - 1 - x)
        dy = min(y, size - 1 - y)
        outside_corner = dx < corner and dy < corner and (corner - dx) ** 2 + (corner - dy) ** 2 > corner ** 2
        if outside_corner:
            row.extend((0, 0, 0, 0))
            continue

        t = y / (size - 1)
        r, g, b = mix(top, bottom, t)
        dist = math.hypot((x - cx) / size, (y - cy) / size)
        glow = max(0, 1 - dist * 2.4)
        r = min(255, round(r + accent[0] * glow * 0.16))
        g = min(255, round(g + accent[1] * glow * 0.13))
        b = min(255, round(b + accent[2] * glow * 0.08))

        book_x0, book_x1 = 260, 764
        book_y0, book_y1 = 265, 760
        spine_x0, spine_x1 = 492, 532
        in_book = book_x0 <= x <= book_x1 and book_y0 <= y <= book_y1
        in_spine = spine_x0 <= x <= spine_x1 and book_y0 <= y <= book_y1
        page_curve = abs(x - cx) / 252
        top_curve = book_y0 + 38 * (page_curve ** 2)
        bottom_curve = book_y1 - 54 * (page_curve ** 2)

        if in_book and top_curve <= y <= bottom_curve:
            side_tint = 0.92 if x < cx else 1.0
            rr, gg, bb = (round(cream[0] * side_tint), round(cream[1] * side_tint), round(cream[2] * side_tint))
            if in_spine:
                rr, gg, bb = accent
            line_hit = False
            for line_y in (365, 435, 505, 575, 645):
                if abs(y - line_y) <= 7 and abs(x - cx) > 52 and book_x0 + 50 < x < book_x1 - 50:
                    line_hit = True
            if line_hit:
                rr, gg, bb = mix((rr, gg, bb), shadow, 0.36)
            r, g, b = rr, gg, bb

        row.extend((r, g, b, 255))
    rows.append(bytes(row))

raw = b"".join(rows)
png = b"\x89PNG\r\n\x1a\n"
png += chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0))
png += chunk(b"IDAT", zlib.compress(raw, 9))
png += chunk(b"IEND", b"")

with open(path, "wb") as f:
    f.write(png)
PY

for icon_size in 16 32 128 256 512; do
  sips -z "$icon_size" "$icon_size" "$ICON_PNG" --out "$ICONSET_DIR/icon_${icon_size}x${icon_size}.png" >/dev/null
  sips -z "$((icon_size * 2))" "$((icon_size * 2))" "$ICON_PNG" --out "$ICONSET_DIR/icon_${icon_size}x${icon_size}@2x.png" >/dev/null
done

iconutil -c icns "$ICONSET_DIR" -o "$ICON_FILE"
rm -rf "$ICONSET_DIR" "$ICON_PNG"

clean_bundle_xattrs "$STAGE_APP_DIR"
if ! /usr/bin/codesign --force --sign "$CODESIGN_IDENTITY" "$STAGE_APP_DIR" >/dev/null 2>&1; then
  clean_bundle_xattrs "$STAGE_APP_DIR"
  if ! /usr/bin/codesign --force --sign "$CODESIGN_IDENTITY" "$STAGE_APP_DIR" >/dev/null 2>&1; then
    if [[ "$SIGNING_MODE" != "adhoc" ]]; then
      echo "Warning: Signing with '$CODESIGN_DISPLAY_NAME' failed; falling back to ad-hoc signing." >&2
      SIGNING_MODE="adhoc"
      CODESIGN_DISPLAY_NAME="ad-hoc"
      /usr/libexec/PlistBuddy -c "Set :NSRCodeSigningMode adhoc" "$CONTENTS_DIR/Info.plist"
      clean_bundle_xattrs "$STAGE_APP_DIR"
      /usr/bin/codesign --force --sign - "$STAGE_APP_DIR" >/dev/null
    else
      exit 1
    fi
  fi
fi
clean_bundle_xattrs "$STAGE_APP_DIR"
/usr/bin/codesign --verify --deep --strict "$STAGE_APP_DIR"

DEST_STAGING_APP="$DIST_DIR/.$APP_NAME.packaging-$$.app"
rm -rf "$DEST_STAGING_APP"
ditto --noextattr --norsrc "$STAGE_APP_DIR" "$DEST_STAGING_APP"
clean_bundle_xattrs "$DEST_STAGING_APP"
rm -rf "$APP_DIR"
mv "$DEST_STAGING_APP" "$APP_DIR"
clean_bundle_xattrs "$APP_DIR"
echo "Signed bundle: $CODESIGN_DISPLAY_NAME ($SIGNING_MODE)"

if [[ "${NSR_INSTALL_TO_APPLICATIONS:-0}" == "1" ]]; then
  mkdir -p "$HOME/Applications"
  rm -rf "$HOME/Applications/$APP_NAME.app"
  rm -rf "$HOME/Applications/$LEGACY_APP_NAME.app"
  cp -R "$APP_DIR" "$HOME/Applications/$APP_NAME.app"
  echo "Installed: $HOME/Applications/$APP_NAME.app"
fi

if [[ "${NSR_CREATE_DESKTOP_ALIAS:-0}" == "1" ]]; then
  DESKTOP_LAUNCHER="$HOME/Desktop/$APP_NAME"
  remove_legacy_desktop_launcher
  if [[ -L "$DESKTOP_LAUNCHER" && "$(readlink "$DESKTOP_LAUNCHER")" == "$APP_DIR" ]]; then
    echo "Desktop launcher already up to date: $DESKTOP_LAUNCHER"
  else
    rm -f "$DESKTOP_LAUNCHER"
    ln -s "$APP_DIR" "$DESKTOP_LAUNCHER"
    echo "Desktop launcher created: $DESKTOP_LAUNCHER"
  fi
fi

echo "Created: $APP_DIR"
echo "Open with: open \"$APP_DIR\""
