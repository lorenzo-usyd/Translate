#!/usr/bin/env bash
# 一键安装：从源码构建并把 Translate.app 装到 /Applications。
# 本地构建的 app 不带 quarantine 标记，不会被 Gatekeeper 拦截。
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="/Applications/Translate.app"

echo "==> 构建并打包"
bash "$ROOT_DIR/Scripts/package-app.sh"

echo "==> 安装到 $DEST"
rm -rf "$DEST"
cp -R "$ROOT_DIR/dist/Translate.app" "$DEST"

echo "==> 启动"
open "$DEST"

cat <<'EOF'

✅ 安装完成。

首次使用还需两步：
1) 授权读取选中文字：
   系统设置 → 隐私与安全性 → 辅助功能 → 打开 "Translate"
2) 配置翻译 API：
   点菜单栏 "译" 图标 → Settings → 填入 MiniMax API Key 并保存

用法：选中任意文字，按 Option + D 翻译。
EOF
