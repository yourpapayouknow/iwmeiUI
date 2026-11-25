---
version: alpha
name: iwmeiUI
description: A reusable visual layer for native Windows controls built with Core UI.
colors:
  primary: "#00B5D4"
  ink: "#102F40"
  orange: "#FF925B"
  ivory: "#F1EBE5"
  night-ink: "#0A2534"
  gray-ink: "#4A6B79"
  cyan-ink: "#006F85"
  cyan-mist: "#D7F5F9"
  orange-ink: "#A94F27"
  orange-mist: "#FFE2D2"
  paper: "#FBF8F5"
  line: "#D8CDC4"
typography:
  title:
    fontFamily: Microsoft YaHei UI
    fontSize: 26px
    fontWeight: 700
  section:
    fontFamily: Microsoft YaHei UI
    fontSize: 18px
    fontWeight: 700
  body:
    fontFamily: Microsoft YaHei UI
    fontSize: 14px
    fontWeight: 400
  caption:
    fontFamily: Microsoft YaHei UI
    fontSize: 12px
    fontWeight: 400
rounded:
  field: 8px
  card: 16px
  pill: 9999px
spacing:
  base: 8px
  control: 16px
  card: 24px
  margin: 32px
components:
  card:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.ink}"
    rounded: "{rounded.card}"
    padding: "{spacing.card}"
  card-outline:
    backgroundColor: "{colors.line}"
    height: 1px
  caption:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.gray-ink}"
    typography: "{typography.caption}"
  navigation-item:
    backgroundColor: "{colors.night-ink}"
    textColor: "{colors.paper}"
    rounded: "{rounded.field}"
    height: 40px
  navigation-item-selected:
    backgroundColor: "{colors.ink}"
    textColor: "{colors.primary}"
    rounded: "{rounded.field}"
    height: 40px
  button-primary:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.night-ink}"
    height: 40px
    rounded: "{rounded.pill}"
  button-secondary:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.ink}"
    height: 40px
    rounded: "{rounded.pill}"
  text-input:
    backgroundColor: "{colors.ivory}"
    textColor: "{colors.ink}"
    height: 44px
    rounded: "{rounded.field}"
  status-info:
    backgroundColor: "{colors.cyan-mist}"
    textColor: "{colors.cyan-ink}"
    rounded: "{rounded.field}"
  status-warning:
    backgroundColor: "{colors.orange-mist}"
    textColor: "{colors.ink}"
    rounded: "{rounded.field}"
  status-warning-indicator:
    backgroundColor: "{colors.orange}"
  status-warning-lip:
    backgroundColor: "{colors.orange-ink}"
    height: 1px
---

# iwmeiUI

## Overview

iwmeiUI 为使用 Core UI 的 Windows 桌面应用提供可复用的主题和控件样式。纸面暖色、深墨和主色青来自用户提供的品牌色板。组件展示程序提供细描边和轻微机械式下缘，延续 KoDogMusic 的触感。

## Colors

主色青用于主要操作和选中状态。暖象牙白是内容背景，纸白是卡片表面，深墨是主要文字，灰墨是辅助文字，细线灰用于边界。夜墨与深墨用于侧栏，浅色文字与选中项保持对比。薄雾青用于信息状态，青墨用于其文字和浅底焦点。提醒用薄雾橙底色、暖橙指示点和橙墨下缘，文字采用深墨。

## Typography

优先使用微软雅黑（Microsoft YaHei UI），由 Windows 处理字体回退。标题 26 DIP、分区标题 18 DIP、正文 14 DIP、辅助文字 12 DIP。用常规与粗体建立层级。

## Layout

间距以 8 DIP 为基准。内容外边距 32 DIP，卡片内边距 24 DIP，常用控件高度为 40 至 44 DIP。左侧分类使用左对齐图标和文字，右侧预览按操作、输入和选择分组。操作卡与反馈放在一起，并使用较宽的一列。输入卡在单独展示时填满内容宽度。自绘窗口按钮融入内容区顶部。

## Elevation & Depth

纸白卡片有 1 DIP 暖灰描边和 1.5 DIP 内侧亮顶缘。卡片下方叠放两块实色透明投影，远层下移 4 DIP 并外扩 3 DIP，近层下移 2 DIP 并外扩 1 DIP。近强远弱的层次参考 Lilt。 [Lilt 阴影](https://github.com/shrenixcodes/Lilt/blob/main/ui/island.slint#L11-L32) · [Lilt 边缘高光](https://github.com/shrenixcodes/Lilt/blob/main/ui/components/glass.slint)

胶囊按钮用 1.5 DIP 下缘。按下时下移 1 DIP 并收起下缘。输入框继续使用暖象牙白凹槽色与独立焦点描边。 [KoDogMusic 胶囊按钮](https://github.com/yourpapayouknow/KoDogMusic/blob/main/apps/desktop/ui/app-window.slint#L31-L68)

## Shapes

按钮和开关采用胶囊形，输入框与状态提示使用 8 DIP 圆角，卡片使用 16 DIP 圆角。复选框保留 Core UI 的方形勾选指示器。

## Components

首版包含卡片、主次按钮、文本输入、开关、复选框和信息及提醒状态。各交互状态沿用 Core UI 的键盘与鼠标事件。输入框有可见标签，开关与复选框保留文字标签，状态提示同时传达文字和颜色。

## Do's and Don'ts

- 每个区域突出一个主操作。
- 为键盘焦点、鼠标按下和禁用提供可见反馈。
- 暖橙仅用于提醒。用文字说明状态，正文与背景保持至少 4.5:1 的对比度。
- 使用系统字形、实色和细描边构成首帧。切换分类时保留控件实例并更新发生变化的选中项。
