# Windows 构建与接入

在已加载 Visual Studio C++ 工具链环境的 PowerShell 7 中，使用 CMake 3.25 及以上版本和 Ninja 构建。

```powershell
git submodule update --init
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build
ctest --test-dir build --output-on-failure
.\build\iwmeiui-demo.exe
```

展示程序可切换控件分类。提醒按钮会更新底部状态，开关可禁用提醒，复选框可在按 Enter 提交后清空输入。

在已有 CMake 工程中加入 iwmeiUI，并链接公开目标。

```cmake
add_subdirectory(path/to/iwmeiUI)
target_link_libraries(my_app PRIVATE iwmeiui::iwmeiui)
```

包含 `iwmeiui.h`。在 Core UI 初始化及创建窗口后可调用 `iwmeiui::wndstyl(window)`，应用微软雅黑、Tab 导航、进程级焦点强调色和 Windows 11 系统标题栏配色。组件工厂返回 `UiWidget` 句柄，布局和事件可继续使用 `ui_widget_add_child`、`ui_widget_on_click` 等 Core UI 接口。用 `iwmeiui::enbl` 同步更新交互状态与禁用样式。

颜色定义位于 `iwmeiui::palette`。控件包括 `crd` 卡片、`bttn` 主次按钮、`txtin` 输入框、`tggl` 开关、`chck` 复选框和 `stts` 状态提示。

核心框架从固定的 Git 子模块提交生成构建副本。这个原生静态版本保留 C/C++ 控件和 `.ui` 标记接口，构建图剥离了 QuickJS 和 `.uix`。每个 CMake 工程应链接同一套 Core UI 目标。
