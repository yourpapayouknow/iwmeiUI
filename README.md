# iwmeiUI

![iwmeiUI 项目标识](readme-badge.png)

iwmeiUI 提供多个平台的 UI 组件与演示。每个平台在独立分支维护，源码位于各分支根目录。

| 平台分支 | 实现 |
| --- | --- |
| [web](https://github.com/yourpapayouknow/iwmeiUI/tree/web) | React、TypeScript 与 Vite |
| [ios](https://github.com/yourpapayouknow/iwmeiUI/tree/ios) | SwiftUI 组件与演示 |
| [android](https://github.com/yourpapayouknow/iwmeiUI/tree/android) | 原 Compose 实现。目前使用 Compose Desktop 和 JVM，配置了 macOS DMG 打包 |
| [windows](https://github.com/yourpapayouknow/iwmeiUI/tree/windows) | 基于 Core UI 的原生 Windows C++ 实现 |

## 快速开始

可以让你的开发助手帮你安装，例如「帮我安装 iwmeiUI 的 Windows 分支并构建演示」。

## 传统开始

将下列命令中的 `web` 替换为目标分支。`--recurse-submodules` 会一并获取 Windows 分支的 Core UI 依赖。

```powershell
git clone --branch web --single-branch --recurse-submodules https://github.com/yourpapayouknow/iwmeiUI.git
cd iwmeiUI
```

- Web 在分支根目录运行 `npm ci` 和 `npm run dev`。用 `npm run build` 生成生产构建。
- iOS 将 `Tokens.swift`、`Primitives.swift`、`Components.swift` 加入 Xcode 工程，按需加入 `Demo.swift`。
- Compose 使用 JDK 21，在分支根目录用已安装的 Gradle 执行 `gradle run`。
- Windows 的构建和接入步骤见 [Windows 构建文档](https://github.com/yourpapayouknow/iwmeiUI/blob/windows/docs/windows.md)。

## 共享资料

旧版项目的[设计令牌](design-tokens.json)、[组件规划](plan.md)和[原始说明](https://github.com/yourpapayouknow/iwmeiUI/blob/7633251b3e53fd9f660471d37687750c30ac9762/README.md)可供参考。
