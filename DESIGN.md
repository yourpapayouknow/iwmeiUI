---
version: alpha
name: iwmeiUI
description: A reusable native Windows theme based on Mirrorage GUI's dark Acrylic surfaces and warm orange accents.
colors:
  primary: "#FB923C"
  orange-highlight: "#FDBA74"
  orange-ink: "#C2410C"
  orange-mist: "#431D0D"
  night: "#141313"
  surface: "#242120"
  surface-elevated: "#2E2925"
  well: "#171514"
  line: "#3B332E"
  rim: "#685950"
  text-primary: "#F5F7FA"
  text-secondary: "#A8A29E"
typography:
  title:
    fontFamily: Microsoft YaHei UI
    fontSize: 22px
    fontWeight: 700
    lineHeight: 1.25
  section:
    fontFamily: Microsoft YaHei UI
    fontSize: 14px
    fontWeight: 700
    lineHeight: 1.35
  body:
    fontFamily: Microsoft YaHei UI
    fontSize: 14px
    fontWeight: 400
    lineHeight: 1.4
  caption:
    fontFamily: Microsoft YaHei UI
    fontSize: 12px
    fontWeight: 400
    lineHeight: 1.3
rounded:
  field: 8px
  card: 12px
  pill: 9999px
spacing:
  base: 8px
  control: 16px
  gutter: 36px
components:
  title-bar:
    textColor: "{colors.text-primary}"
    height: 48px
  content-pane:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.text-primary}"
    padding: "{spacing.gutter}"
  card:
    backgroundColor: "{colors.surface-elevated}"
    textColor: "{colors.text-primary}"
    rounded: "{rounded.card}"
    padding: "{spacing.control}"
  card-outline:
    backgroundColor: "{colors.line}"
    height: 1px
  card-rim:
    backgroundColor: "{colors.rim}"
    height: 1.5px
  caption:
    backgroundColor: "{colors.surface-elevated}"
    textColor: "{colors.text-secondary}"
    typography: "{typography.caption}"
  navigation-item:
    backgroundColor: "{colors.night}"
    textColor: "{colors.text-primary}"
    rounded: "{rounded.field}"
    height: 36px
  navigation-item-selected:
    backgroundColor: "{colors.surface-elevated}"
    textColor: "{colors.text-primary}"
    rounded: "{rounded.field}"
    height: 36px
  button-primary:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.night}"
    height: 36px
    rounded: "{rounded.pill}"
  button-secondary:
    backgroundColor: "{colors.surface-elevated}"
    textColor: "{colors.text-primary}"
    height: 36px
    rounded: "{rounded.pill}"
  text-input:
    backgroundColor: "{colors.well}"
    textColor: "{colors.text-primary}"
    height: 38px
    rounded: "{rounded.field}"
  status-info:
    backgroundColor: "{colors.orange-mist}"
    textColor: "{colors.orange-highlight}"
    height: 36px
    rounded: "{rounded.field}"
  status-warning:
    backgroundColor: "{colors.orange-mist}"
    textColor: "{colors.primary}"
    height: 36px
    rounded: "{rounded.field}"
  status-warning-lip:
    backgroundColor: "{colors.orange-ink}"
    height: 1px
---

# iwmeiUI

## Overview

iwmeiUI 为 Core UI 原生 Windows 应用提供可复用的深色主题。采用 Mirrorage GUI 的暖黑 Acrylic 背板、暖橙强调、磨砂卡片与机械下缘。组件展示用于试用库内的导航、动作、输入与选择控件。

## Colors

暖黑为窗体底色，深暖灰用于内容区和卡片，输入框采用更暗的凹槽底色。近白色用于正文，暖灰色用于辅助文字和未选图标。主色橙用于主操作、选中指示和活动控件，亮橙用于悬停与输入焦点。暗橙信息条采用亮橙文字，提醒条采用主色橙文字和橙墨下缘。

## Typography

优先使用 Microsoft YaHei UI，并由 Windows 处理字形回退。内容标题为 22 DIP 粗体，卡片标题为 14 DIP 粗体，正文和按钮为 14 DIP，辅助文字为 12 DIP。

## Layout

展示窗口顶部为 48 DIP 全宽标题栏，左侧为 240 DIP 分类导航，右侧内容区水平留白 36 DIP。间距以 8 DIP 为基准，卡片内边距为 16 DIP。按钮和反馈同组，输入卡在独立分类下填满内容宽度。设置说明通过悬浮提示提供。

## Elevation & Depth

在支持系统 Acrylic 的无边框窗口中，DWM 把背景延展到整个客户区，DirectComposition 以预乘透明交换链呈现。侧栏透过暖黑底板显示玻璃，内容区填充较深的半透明面，卡片叠加 1 DIP 描边、1.5 DIP 内侧亮顶缘与双层投影。系统不支持 Acrylic 时使用深色背景。胶囊按钮悬停提亮，按下时下移 1 DIP 并收起 1.5 DIP 下缘。

## Shapes

卡片使用 12 DIP 圆角，导航、输入框和提示条使用 8 DIP 圆角。按钮和开关使用胶囊形，复选框保留方形勾选指示器。

## Components

- **导航**采用 36 DIP 行高和左侧橙色选中条，选中时图标填橙。展示程序使用 Mirrorage 同款 [MingCute SVG](https://github.com/mingcute-design/mingcute-icons)。
- **主次按钮**高度均为 36 DIP，主按钮为亮橙底，次按钮为深暖灰底。
- **单行输入**采用 38 DIP 暗色凹槽，提供独立的焦点描边、光标和选区。
- **开关与复选框**使用原生交互和橙色选中反馈。
- **状态提示**通过文字与指示点传达状态，提醒状态增加橙墨下缘。

## Do's and Don'ts

- 每个区域突出一个主操作，保留键盘焦点、鼠标按下与禁用反馈。
- 正文与背景保持至少 4.5:1 的对比度，状态信息同时使用文字与颜色。
- 保持卡片单层，依靠表面透明度、细描边与顶部高光区分层级。
- 切换分类时保留控件实例，并更新导航选中状态。
