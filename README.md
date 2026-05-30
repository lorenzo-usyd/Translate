# Translate

macOS 划词翻译工具。应用常驻菜单栏，选中任意文字后按 `Option + D`，调用 MiniMax 大模型翻译，并在浮窗中**流式逐字**展示译文。

![platform](https://img.shields.io/badge/platform-macOS%2014%2B-blue)
![swift](https://img.shields.io/badge/Swift-6-orange)

## 功能

- 菜单栏常驻，全局快捷键 `Option + D`
- 选中文字读取：Accessibility API 优先，失败回退到模拟 `Cmd+C`
- MiniMax / OpenAI-compatible Chat Completions 接口
- **流式打字机输出**：译文随模型生成逐字显示，自动剥离思考内容（只给最终译文）
- 内置提示词领域：通用 / 计算机 / 金融 / 医学
- API Key 安全存储在系统 **Keychain**，不写入磁盘明文
- 设置项：API Key、Base URL、Model、目标语言、默认提示词模式

## 环境要求

- macOS 14 或更高
- [Xcode](https://developer.apple.com/xcode/) 或 Command Line Tools（提供 Swift 6 工具链）
  ```bash
  xcode-select --install
  ```
- 一个 [MiniMax](https://platform.minimaxi.com/) API Key（需订阅 Token Plan 才有额度）

## 快速安装（推荐）

一条命令从源码构建并装到 `/Applications`：

```bash
git clone <你的仓库地址> Translate
cd Translate
./Scripts/install.sh
```

本地构建的 app **不带 quarantine 标记**，不会被 Gatekeeper 拦截。

安装后还需两步：

1. **授权读取选中文字**：系统设置 → 隐私与安全性 → 辅助功能 → 打开 `Translate`
2. **配置 API**：点菜单栏 `译` 图标 → Settings → 填入 MiniMax API Key 并保存

然后选中任意文字，按 `Option + D` 翻译。

## 手动构建

```bash
# 开发运行
swift run

# 打包成 .app
./Scripts/package-app.sh
open dist/Translate.app
```

## 默认 MiniMax 配置

```text
Base URL: https://api.minimaxi.com/v1/chat/completions   # 国内站
Model:    MiniMax-M2.7
```

> ⚠️ **国内站与国际站的 Key 不通用**：
> - 国内 Key（platform.minimaxi.com）→ Base URL 用 `https://api.minimaxi.com/v1/chat/completions`
> - 国际 Key（minimax.io）→ Base URL 用 `https://api.minimax.io/v1/chat/completions`
>
> Key 与 Base URL 不匹配会返回 `invalid api key (2049)` 的 401 错误。

可在设置页随时替换 Base URL 和模型名。

## 代码签名说明

打包脚本默认用本机自签名证书 `Translate Local Signing`（不存在时回退到 ad-hoc）。
ad-hoc 签名的 app **每次重新编译都会让辅助功能授权失效**，需要重新授权。
如果你有 Apple Developer ID 证书，可以用环境变量指定，授权就能稳定保留：

```bash
SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" ./Scripts/package-app.sh
```

## 从 Release 下载安装（备选）

由于本项目未做 Apple 公证（notarization），下载预编译包后首次打开会被 Gatekeeper 拦截。
解除限制：

```bash
xattr -dr com.apple.quarantine /Applications/Translate.app
```

或在「访达」中右键 → 打开 → 确认打开。**建议优先用源码安装。**

## 路线图

- [ ] 自定义快捷键
- [ ] 浮窗内切换提示词模式并重新翻译
- [ ] 翻译历史记录
- [ ] 开机自启
- [ ] 正式签名与 notarization

## License

[MIT](LICENSE)
