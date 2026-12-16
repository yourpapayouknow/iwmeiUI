![iwmeiUI 项目标识](readme-badge.png)

# iwmeiui-slint

从 [KoDogMusic 桌面端](https://github.com/yourpapayouknow/KoDogMusic/tree/22b26d0fcdae222f594f84c1e2a58474603e2ba1/apps/desktop/ui) 提取的 Slint 组件库。统一入口 `@iwmeiui` 提供主题、图标、立体按钮、折页标签、列表和弹窗。接入时不需要播放器、登录服务、网络请求或 Windows 应用外壳。

## 快速开始

准备 Rust 1.92 或更高版本、当前系统的桌面构建工具链，以及可显示中文的系统字体。首次构建需要下载 Cargo 依赖。

```sh
git clone --branch slint --single-branch https://github.com/yourpapayouknow/iwmeiUI.git iwmeiui-slint
cd iwmeiui-slint
cargo run -p gallery --locked
```

[图标工作台](examples/gallery/ui/gallery.slint) 是一个独立的 Rust 应用。输入 `mon`，点击匹配的「显示器」一行，拖动滑块调整缩放，切换「外观」修改网格和按钮样式。右上角切换系统、浅色和深色主题。「恢复默认」只重置预览，不改变主题。

## 接入已有 Rust 项目

**1. 在应用的 `Cargo.toml` 合并以下依赖。** `slint` 是运行库，`iwmeiui-slint` 只用于构建。使用本地检出时，可将 Git 依赖改为 `iwmeiui-slint = { path = "../iwmeiui-slint" }`。

```toml
[dependencies]
slint = { version = "=1.18.1", default-features = false, features = [
    "std", "backend-winit", "renderer-software", "software-renderer-path",
    "accessibility", "compat-1-18"
] }

[build-dependencies]
iwmeiui-slint = { git = "https://github.com/yourpapayouknow/iwmeiUI.git", branch = "slint" }
```

**2. 在应用根目录的 `build.rs` 中编译自己的窗口。**

```rust
fn main() {
    iwmeiui_slint::compile("ui/main.slint").unwrap();
}
```

**3. 在 `ui/main.slint` 导入组件。** 下面的按钮可在浅色和深色之间切换。

```slint
import { Theme, PillButton } from "@iwmeiui";

export component App inherits Window {
    width: 320px;
    height: 180px;
    background: Theme.bg;
    PillButton {
        width: 116px; height: 32px;
        text: Theme.dark ? "切换为浅色" : "切换为深色";
        kind: 1;
        clicked => { Theme.mode = Theme.dark ? 1 : 2; }
    }
}
```

**4. 在 `src/main.rs` 启动窗口，运行 `cargo run`。**

```rust
slint::include_modules!();

fn main() -> Result<(), slint::PlatformError> {
    App::new()?.run()
}
```

如果已经使用 `slint-build`，请用 `iwmeiui_slint::compiler_config()` 继续配置，或将 `"iwmeiui"` 映射到 `iwmeiui_slint::library_path()`，合并进现有的 [`with_library_paths`](https://docs.slint.dev/latest/docs/rust/slint_build/struct.CompilerConfiguration#method.with_library_paths)。只需编译一次。其他 Slint 宿主可直接从 [ui/iwmeiui.slint](ui/iwmeiui.slint) 按相对路径导入，保留整个 `ui/` 目录结构。

## 公共接口

| 场景 | 组件或全局对象 |
| --- | --- |
| 颜色与图标 | [Theme](ui/theme.slint) 的 `mode`：0 跟随系统，1 浅色，2 深色。[Icons](ui/icons.slint) 提供 25 个 SVG 引用，例如 `Icons.palette` |
| 操作 | `TextButton`、`PillButton`、`IconButton`、`RoundIcon` |
| 导航与选择 | `WindowHeader`、`FolderTab`、`FolderTabs`、`Segment`、`Switch`、`CheckRow` |
| 输入与调节 | `SearchField`、`SeekBar` |
| 内容与设置 | `ListRow`、`SettingsRow`、`Avatar`、`EmptyState`、`CoverFlowView` |
| 浮层 | `MenuPanel`、`MenuRow`、`DialogCard` |

宿主保存状态。例如 `Segment` 通过 `picked(index)` 请求切换，宿主更新 `selected`；`SeekBar` 的 `changed(value, finished)` 区分拖动与提交。`SearchField.text` 支持双向绑定。`WindowHeader.selected` 为 -1 时选中首页，其他标签从 0 编号。保留系统标题栏时无需开启自绘窗口按钮；最小化、拖动和关闭操作由宿主响应。显示 `DialogCard` 时，宿主应像示例一样禁用背景控件，防止 Tab 键把焦点移出弹窗。具体属性和默认值见 [组件源码](ui/components)。

## 可选模块

**卡片轮播。** [CoverFlowView](ui/components/cover-flow-view.slint) 显示宿主传入的图像，发出拖动、滚轮和点击事件。需要透视投影和惯性时，在应用运行依赖中加入 [iwmeiui-coverflow](coverflow)，与构建依赖使用同一仓库和分支。它不依赖音乐数据。

```toml
[dependencies]
iwmeiui-coverflow = { git = "https://github.com/yourpapayouknow/iwmeiUI.git", branch = "slint" }
```

将宿主的 `SharedPixelBuffer<Rgba8Pixel>` 转成卡片，把生成的 `frame` 绑定到 `CoverFlowView.source`：

```rust
use iwmeiui_coverflow::{Card, CoverFlow};
let mut flow = CoverFlow::default();
flow.set_items(vec![Card::new(pixels)]);
let frame = slint::Image::from_rgba8(flow.render(360, 274, [241, 235, 229]));
```

拖动时依次调用 `begin_drag()`、`drag_by(dx, viewport_width)`、`end_drag(min_travel)`，取消则调用 `cancel_drag()`。拖动以逻辑像素计，渲染以物理像素计。`is_active()` 为真时用 `step(dt_ms)` 推进，帧变化后再渲染。

**软件渲染器补丁。** 普通控件默认使用官方 Slint 1.18.1。复用帧缓冲（`ReusedBuffer`）时建议启用补丁，避免字形缓存淘汰或缩放变化后显示错误。在本仓库根目录执行：

```sh
bash renderer/prepare.sh
cargo test --manifest-path renderer/probe/Cargo.toml
```

然后在**应用工作区根目录**的 `Cargo.toml` 加上以下内容（路径按实际检出位置调整）。只在依赖库中配置补丁不会生效。用 `cargo tree -i i-slint-renderer-software` 确认加载的是本地路径。

```toml
[patch.crates-io]
i-slint-renderer-software = { path = "../iwmeiui-slint/renderer/build/i-slint-renderer-software-1.18.1" }
```

## 验证与来源

`cargo test --workspace --locked` 在不打开桌面窗口的情况下验证组件和示例交互。可选渲染器回归测试使用上面的独立命令。

框架沿用 [iwmeiUI 的 AGPL-3.0](LICENSE)。源项目代码与资源保留 [KoDogMusic MIT 许可](LICENSES/KoDogMusic.txt)；标注 MingCute 的图标保留 [Apache-2.0 许可](ui/assets/icons/LICENSE-MingCute.txt)。可选补丁基于 Slint 1.18.1 和 KoDogMusic 的修改，[上游许可](renderer/LICENSES) 单独保留。

[其他平台](https://github.com/yourpapayouknow/iwmeiUI/tree/main) · [共享设计令牌](design-tokens.json) · [跨平台规划](plan.md) · [原始说明](https://github.com/yourpapayouknow/iwmeiUI/blob/7633251b3e53fd9f660471d37687750c30ac9762/README.md)。本分支运行时以 `Theme` 和 [公共导出](ui/iwmeiui.slint) 为准。
