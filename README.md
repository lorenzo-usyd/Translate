# Translate

macOS 划词翻译原型。应用常驻菜单栏，按 `Option + D` 读取当前选中文字，调用 MiniMax API 翻译，并在浮窗中展示结果。

## 当前功能

- 菜单栏常驻应用
- 全局快捷键：`Option + D`
- 选中文字读取：Accessibility API 优先，失败后 fallback 到模拟 `Cmd+C`
- MiniMax/OpenAI-compatible Chat Completions API
- 内置提示词模式：
  - 通用
  - 计算机
  - 金融
  - 医学
- 设置页：
  - API Key
  - Base URL
  - Model
  - 目标语言
  - 默认提示词模式

## 运行

开发运行：

```bash
swift run
```

打包成 `.app`：

```bash
./Scripts/package-app.sh
open dist/Translate.app
```

首次使用需要在系统设置中授权：

```text
系统设置 -> 隐私与安全性 -> 辅助功能 -> Translate
```

## 默认 MiniMax 配置

默认使用 OpenAI-compatible 接口：

```text
Base URL: https://api.minimax.io/v1/chat/completions
Model: MiniMax-M2.7
```

如果你的账号或代理使用不同入口，可以在设置页替换 Base URL 和模型名。

## 下一步

- 支持自定义快捷键
- 支持翻译浮窗内切换提示词模式后重新翻译
- 支持历史记录
- 增加开机自启
- 增加正式签名和 notarization
