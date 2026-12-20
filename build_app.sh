#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

APP_NAME="BreezeMac"
BUILD_DIR="$SCRIPT_DIR/.build-clt"
APP_BUNDLE="$SCRIPT_DIR/dist/${APP_NAME}.app"
CONTENTS="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS/MacOS"
RESOURCES_DIR="$CONTENTS/Resources"

SDK="$(xcrun --show-sdk-path)"
MODE="${1:-universal}"

build_arch() {
    local ARCH="$1"
    local OUT_DIR="$BUILD_DIR/$ARCH"
    local TARGET="${ARCH}-apple-macos13.0"

    echo "==> Compilando para ${TARGET}..."
    mkdir -p "$OUT_DIR"

    # 1. CSMC (C IOKit bridge)
    clang -O2 -arch "$ARCH" -mmacosx-version-min=13.0 -isysroot "$SDK" \
        -I Sources/CSMC/include \
        -c Sources/CSMC/smc_bridge.c \
        -o "$OUT_DIR/smc_bridge.o"

    # 2. BreezeCore (Swift static module)
    swiftc -O -whole-module-optimization -sdk "$SDK" -target "$TARGET" \
        -I Sources/CSMC/include \
        -module-name BreezeCore \
        -parse-as-library \
        -emit-module -emit-module-path "$OUT_DIR/BreezeCore.swiftmodule" \
        -emit-library -static -o "$OUT_DIR/libBreezeCore.a" \
        Sources/BreezeCore/Models.swift \
        Sources/BreezeCore/SMCController.swift

    # 3. breezemac-helper (CLI)
    swiftc -O -sdk "$SDK" -target "$TARGET" \
        -I Sources/CSMC/include -I "$OUT_DIR" \
        -L "$OUT_DIR" -lBreezeCore \
        -Xlinker "$OUT_DIR/smc_bridge.o" \
        Sources/BreezeHelper/main.swift \
        -framework IOKit -framework CoreFoundation \
        -o "$OUT_DIR/breezemac-helper"

    # 4. BreezeMac (SwiftUI App)
    swiftc -O -whole-module-optimization -sdk "$SDK" -target "$TARGET" \
        -I Sources/CSMC/include -I "$OUT_DIR" \
        -L "$OUT_DIR" -lBreezeCore \
        -Xlinker "$OUT_DIR/smc_bridge.o" \
        -parse-as-library \
        Sources/BreezeMac/BreezeMacApp.swift \
        Sources/BreezeMac/FanManager.swift \
        Sources/BreezeMac/Localization.swift \
        Sources/BreezeMac/DashboardView.swift \
        Sources/BreezeMac/FanControlSheet.swift \
        Sources/BreezeMac/MenuBarView.swift \
        Sources/BreezeMac/SettingsView.swift \
        Sources/BreezeMac/DonationView.swift \
        -framework IOKit -framework CoreFoundation -framework AppKit -framework SwiftUI \
        -o "$OUT_DIR/BreezeMac"
}

rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

if [[ "$MODE" == "--native" ]]; then
    HOST_ARCH="$(uname -m)"
    build_arch "$HOST_ARCH"
    MAIN_BIN="$BUILD_DIR/$HOST_ARCH/BreezeMac"
    HELPER_BIN="$BUILD_DIR/$HOST_ARCH/breezemac-helper"
else
    build_arch "x86_64"
    build_arch "arm64"

    echo "==> Combinando binarios en formato Universal (x86_64 + arm64) con lipo..."
    lipo -create \
        "$BUILD_DIR/x86_64/BreezeMac" \
        "$BUILD_DIR/arm64/BreezeMac" \
        -output "$BUILD_DIR/BreezeMac"

    lipo -create \
        "$BUILD_DIR/x86_64/breezemac-helper" \
        "$BUILD_DIR/arm64/breezemac-helper" \
        -output "$BUILD_DIR/breezemac-helper"

    MAIN_BIN="$BUILD_DIR/BreezeMac"
    HELPER_BIN="$BUILD_DIR/breezemac-helper"
fi

echo "==> Empaquetando ${APP_NAME}.app..."
rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

cp "$MAIN_BIN" "$MACOS_DIR/$APP_NAME"
cp "$HELPER_BIN" "$RESOURCES_DIR/breezemac-helper"
chmod 755 "$MACOS_DIR/$APP_NAME" "$RESOURCES_DIR/breezemac-helper"

# Generate native AppIcon.icns from Assets/AppIcon-1024.png (Apple-style HIG master icon)
ICONSET_DIR="$SCRIPT_DIR/dist/AppIcon.iconset"
rm -rf "$ICONSET_DIR"
mkdir -p "$ICONSET_DIR"

MASTER_ICON="$SCRIPT_DIR/Assets/AppIcon-1024.png"
if [[ -f "$MASTER_ICON" ]] && command -v sips >/dev/null 2>&1; then
    echo "==> Generando AppIcon.icns desde Assets/AppIcon-1024.png..."
    sips -z 16 16     "$MASTER_ICON" --out "$ICONSET_DIR/icon_16x16.png"      >/dev/null
    sips -z 32 32     "$MASTER_ICON" --out "$ICONSET_DIR/icon_16x16@2x.png"   >/dev/null
    sips -z 32 32     "$MASTER_ICON" --out "$ICONSET_DIR/icon_32x32.png"      >/dev/null
    sips -z 64 64     "$MASTER_ICON" --out "$ICONSET_DIR/icon_32x32@2x.png"   >/dev/null
    sips -z 128 128   "$MASTER_ICON" --out "$ICONSET_DIR/icon_128x128.png"    >/dev/null
    sips -z 256 256   "$MASTER_ICON" --out "$ICONSET_DIR/icon_128x128@2x.png" >/dev/null
    sips -z 256 256   "$MASTER_ICON" --out "$ICONSET_DIR/icon_256x256.png"    >/dev/null
    sips -z 512 512   "$MASTER_ICON" --out "$ICONSET_DIR/icon_256x256@2x.png" >/dev/null
    sips -z 512 512   "$MASTER_ICON" --out "$ICONSET_DIR/icon_512x512.png"    >/dev/null
    cp "$MASTER_ICON"                      "$ICONSET_DIR/icon_512x512@2x.png"
else
    swift -sdk "$SDK" - "$ICONSET_DIR" <<'SWIFT_EOF'
import AppKit

let outDir = CommandLine.arguments[1]
let sizes: [(String, Int)] = [
    ("icon_16x16.png", 16), ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32), ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128), ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256), ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512), ("icon_512x512@2x.png", 1024)
]
for (filename, px) in sizes {
    let size = CGFloat(px)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let path = NSBezierPath(roundedRect: NSRect(x: size*0.08, y: size*0.08, width: size*0.84, height: size*0.84), xRadius: size*0.22, yRadius: size*0.22)
    NSGradient(starting: NSColor(calibratedRed: 0.07, green: 0.45, blue: 0.92, alpha: 1), ending: NSColor(calibratedRed: 0.05, green: 0.78, blue: 0.88, alpha: 1))!.draw(in: path, angle: -45)
    NSGraphicsContext.restoreGraphicsState()
    if let png = rep.representation(using: .png, properties: [:]) {
        try? png.write(to: URL(fileURLWithPath: outDir).appendingPathComponent(filename))
    }
}
SWIFT_EOF
fi

if command -v iconutil >/dev/null 2>&1; then
    iconutil -c icns "$ICONSET_DIR" -o "$RESOURCES_DIR/AppIcon.icns" || true
fi
rm -rf "$ICONSET_DIR"

cat > "$CONTENTS/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>es</string>
    <key>CFBundleDisplayName</key>
    <string>BreezeMac</string>
    <key>CFBundleExecutable</key>
    <string>BreezeMac</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.breezemac.app</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>BreezeMac</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.1.1</string>
    <key>CFBundleVersion</key>
    <string>3</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.utilities</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSHumanReadableCopyright</key>
    <string>MIT License — 100% Gratuito y de Código Abierto</string>
</dict>
</plist>
EOF

echo "==> Firmando paquete localmente (ad-hoc)..."
codesign --force --deep --sign - "$APP_BUNDLE" >/dev/null 2>&1 || true

echo "==> Arquitecturas verificadas:"
lipo -info "$MACOS_DIR/$APP_NAME"
lipo -info "$RESOURCES_DIR/breezemac-helper"

echo ""
echo "✅ Compilación completada:"
echo "   $APP_BUNDLE"
