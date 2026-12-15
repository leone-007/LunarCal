#!/bin/bash
# 编译并打包「农历日历」菜单栏应用
set -e

ROOT="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="农历日历"
BIN_NAME="LunarCal"
BUILD_DIR="$ROOT/build"
APP_DIR="$BUILD_DIR/$APP_NAME.app"
CONTENTS="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS/MacOS"
RES_DIR="$CONTENTS/Resources"

echo "==> 清理旧构建…"
rm -rf "$BUILD_DIR"
mkdir -p "$MACOS_DIR" "$RES_DIR"

echo "==> 编译 Swift 源码…"
swiftc \
    -O \
    -sdk /Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk \
    -target arm64-apple-macosx13.0 \
    -framework AppKit \
    -framework SwiftUI \
    -framework ServiceManagement \
    "$ROOT/Sources/AppDelegate.swift" \
    "$ROOT/Sources/Lunar.swift" \
    "$ROOT/Sources/AppSettings.swift" \
    "$ROOT/Sources/CalendarPanelView.swift" \
    "$ROOT/Sources/SettingsView.swift" \
    "$ROOT/Sources/CalendarSubscription.swift" \
    "$ROOT/Sources/ICSFileParser.swift" \
    -o "$MACOS_DIR/$BIN_NAME"

echo "==> 写入 Info.plist…"
cp "$ROOT/Info.plist" "$CONTENTS/Info.plist"

echo "==> 生成应用图标…"
if [ -f "$ROOT/Resources/AppIcon.png" ]; then
    ICONSET="$BUILD_DIR/AppIcon.iconset"
    rm -rf "$ICONSET"
    mkdir -p "$ICONSET"
    SRC="$ROOT/Resources/AppIcon.png"
    sips -z 16 16     "$SRC" --out "$ICONSET/icon_16x16.png"        >/dev/null 2>&1
    sips -z 32 32     "$SRC" --out "$ICONSET/icon_16x16@2x.png"     >/dev/null 2>&1
    sips -z 32 32     "$SRC" --out "$ICONSET/icon_32x32.png"        >/dev/null 2>&1
    sips -z 64 64     "$SRC" --out "$ICONSET/icon_32x32@2x.png"     >/dev/null 2>&1
    sips -z 128 128   "$SRC" --out "$ICONSET/icon_128x128.png"      >/dev/null 2>&1
    sips -z 256 256   "$SRC" --out "$ICONSET/icon_128x128@2x.png"   >/dev/null 2>&1
    sips -z 256 256   "$SRC" --out "$ICONSET/icon_256x256.png"      >/dev/null 2>&1
    sips -z 512 512   "$SRC" --out "$ICONSET/icon_256x256@2x.png"   >/dev/null 2>&1
    sips -z 512 512   "$SRC" --out "$ICONSET/icon_512x512.png"      >/dev/null 2>&1
    sips -z 1024 1024 "$SRC" --out "$ICONSET/icon_512x512@2x.png"   >/dev/null 2>&1
    iconutil -c icns "$ICONSET" -o "$RES_DIR/AppIcon.icns"
    echo "  (图标已生成)"
else
    echo "  (未找到 Resources/AppIcon.png，跳过图标)"
fi

echo "==> 生成代码签名（ad-hoc）…"
codesign --force --deep --sign - "$APP_DIR" 2>/dev/null || echo "  (ad-hoc 签名跳过)"

echo ""
echo "✅ 构建完成：$APP_DIR"
echo "   双击即可运行（首次可能需在「系统设置 > 隐私与安全性」中允许）"
