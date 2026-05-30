#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_DIR="$ROOT_DIR/dist/Translate.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"

# 代码签名身份。用稳定的证书代替 ad-hoc(-)签名，否则每次重建二进制哈希都会变，
# 辅助功能权限就会失效需要重新授权。
# 可用环境变量覆盖，例如用正式证书：
#   SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" ./Scripts/package-app.sh
# 若指定的身份不存在，回退到 ad-hoc 并提醒。
SIGN_IDENTITY="${SIGN_IDENTITY:-Translate Local Signing}"

cd "$ROOT_DIR"
swift build -c release

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR"

cp "$ROOT_DIR/.build/release/Translate" "$MACOS_DIR/Translate"

cat > "$CONTENTS_DIR/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>zh_CN</string>
    <key>CFBundleExecutable</key>
    <string>Translate</string>
    <key>CFBundleIdentifier</key>
    <string>local.translate.selection</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>Translate</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>0.1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
</dict>
</plist>
PLIST

xattr -cr "$APP_DIR"

if security find-identity -p codesigning 2>/dev/null | grep -q "$SIGN_IDENTITY"; then
    codesign --force --deep --sign "$SIGN_IDENTITY" "$APP_DIR"
    echo "Signed with stable identity: $SIGN_IDENTITY"
else
    echo "WARNING: signing identity '$SIGN_IDENTITY' not found, falling back to ad-hoc." >&2
    echo "         Accessibility permission will need re-granting after each rebuild." >&2
    codesign --force --deep --sign - "$APP_DIR"
fi

echo "Created $APP_DIR"
