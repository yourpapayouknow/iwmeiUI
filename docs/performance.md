# 界面参考与性能对测

## 界面参考

- WinUI Gallery 的侧栏用图标、短标签和明确的选中态建立导航层级。iwmeiUI 把这些做法落在夜墨侧栏的左对齐按钮上，选中时用深墨底和主色青。图标复用 Windows 系统字形。 [WinUI Gallery 导航实现](https://github.com/microsoft/WinUI-Gallery/blob/main/WinUIGallery/MainWindow.xaml.cs) · [系统字形表](https://learn.microsoft.com/en-us/windows/apps/design/iconography/segoe-ui-symbol-font)
- PowerToys 把控件和其作用说明放在同一设置单元。新版将开关、复选框分别成组，并把提醒反馈放在触发按钮下方。 [PowerToys 设置页源码](https://github.com/microsoft/PowerToys/blob/main/src/settings-ui/Settings.UI/SettingsXAML/Views/MouseWithoutBordersPage.xaml)
- Windows Terminal 的顶部控件与窗口共享背景。iwmeiUI 延续自绘窗口布局，右上角的窗口按钮与暖象牙白内容区共用底色。 [Windows Terminal 顶部区域源码](https://github.com/microsoft/terminal/blob/main/src/cascadia/TerminalApp/TerminalPage.cpp)
- KoDogMusic 提供纸白表面、轻描边与按钮下缘的参考。新版继续使用已确认的 iwmeiUI 色板和微软雅黑。 [KoDogMusic 主题源码](https://github.com/yourpapayouknow/KoDogMusic/blob/main/apps/desktop/ui/theme.slint)

侧栏样式由 `navbtn` 和 `navsel` 暴露给组件库接入方。切换分类时只更新前后两个导航项的选中样式，并复用现有卡片与输入控件。正常启动直接走 Core UI 的首帧显示路径，省去展示程序原先的重复排版。

## 同机对测

### 平面版的历史结果

Windows 11 26200 x64，Intel Core i5-12490F，175% 显示缩放，三组均为 1080 × 620 DIP 客户区。C# 基线使用 .NET 10 JIT、Windows App SDK 2.7.0 和 WinUI 3 Release x64。基线使用功能相当的导航、卡片、按钮、输入框、开关、复选框和状态反馈。

| 指标 | iwmeiUI 旧版 | iwmeiUI 新版 | C# WinUI 3 |
| --- | ---: | ---: | ---: |
| 首帧中位数 | 254.40 ms | 236.75 ms | 484.60 ms |
| 首帧 P95 | 270.48 ms | 296.33 ms | 487.97 ms |
| 空闲私有提交中位数 | 53.17 MiB | 53.39 MiB | 91.73 MiB |
| 空闲私有工作集中位数 | 11.85 MiB | 12.00 MiB | 33.40 MiB |
| 空闲总工作集中位数 | 49.78 MiB | 49.94 MiB | 131.20 MiB |
| 点击提醒至画面反馈 P95 | 32.17 ms | 31.94 ms | — |

新版对 WinUI 3 基线的首帧中位数低 **51.1%**，空闲私有提交少 **41.8%**，空闲私有工作集少 **64.1%**。对旧版，首帧中位数少 17.65 ms，首帧 P95 多 25.85 ms，私有提交多 0.22 MiB，提醒交互 P95 相近。

每组在一次预热后交错启动 15 个新进程。首帧从启动进程计时，直到实际客户区大小达标并从屏幕读到侧栏与内容区的特征色。这个数字代表暖缓存下可识别的内容首帧。程序前台空闲 1.2 秒后读取目标进程的内存计数器。提醒测试发送客户区鼠标消息，并计时到提醒色在屏幕上出现，两版 iwmeiUI 各 45 次。P95 按 nearest-rank 计算，15 次启动的 P95 对应最慢一次。 [Windows 启动性能指南](https://learn.microsoft.com/windows/apps/develop/performance/app-startup-performance) · [Windows 进程内存计数器](https://learn.microsoft.com/windows/win32/api/psapi/ns-psapi-process_memory_counters_ex2)

结果适用于这台机器、此展示场景和上述 C# 基线配置。C++ Release 构建、CTest 交互检查、设计 lint 以及默认与最小尺寸的渲染检查均通过。生产程序继续使用静态 Core UI 和 C++ 事件路径。WinUI 3 工程仅用于对测。

### 质感版复测

同一台机器，200% 显示缩放，客户区仍为 1080 × 620 DIP。三组各预热一次，再交错运行各 15 次。使用 Win32 `PrintWindow` 捕获目标客户区识别首帧特征色和提醒反馈，计时包含捕获开销。旧表采用桌面像素取样，两张表各自比较组内数据。 [PrintWindow](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-printwindow)

| 指标 | iwmeiUI 平面版 | iwmeiUI 质感版 | C# WinUI 3 |
| --- | ---: | ---: | ---: |
| 首帧中位数 | 207.23 ms | 206.02 ms | 439.39 ms |
| 首帧 P95 | 210.31 ms | 256.19 ms | 491.80 ms |
| 空闲私有提交中位数 | 52.44 MiB | 58.23 MiB | 91.38 MiB |
| 空闲私有工作集中位数 | 11.52 MiB | 11.86 MiB | 33.59 MiB |
| 点击提醒至画面反馈 P95 | 52.12 ms | 51.98 ms | — |

质感版对 C# WinUI 3 基线的首帧中位数低 53.1%，空闲私有提交少 36.3%。对平面版，首帧中位数和提醒 P95 接近，首帧 P95 多 45.88 ms，空闲私有提交多 5.79 MiB。

## 复跑

在 Windows App Runtime 2.7 和 .NET 10 SDK 可用的机器上，从项目根目录在 PowerShell 7 运行以下命令。准备提交 `8bba80e` 的 Release 可执行文件作为平面版，当前源码按 [Windows 构建说明](windows.md) 生成质感版。运行时让测试窗口留在同一显示器。

```powershell
dotnet.exe build benchmarks/WinUI3/WinUI3Bench.csproj -c Release --artifacts-path build/perf/dotnet
pwsh.exe -NoProfile -File benchmarks/measure.ps1 -Before build/perf/iwmeiui-polished-flat.exe -Runs 15 -Output build/perf/results-depth.json
```

原始样本输出包含窗口尺寸、DPI、进程内存和提醒延迟。对照工程采用微软公开的非打包样例配置。 [WinUI 3 非打包样例](https://github.com/microsoft/winappCli/tree/main/samples/winui-unpackaged-app)
