#pragma once

#include <ui_core.h>

namespace iwmeiui {

namespace palette {

// 将截图中的 RGB 色值转换为 Core UI 颜色。
constexpr UiColor rgb(unsigned value) {
    return {((value >> 16) & 0xff) / 255.0f, ((value >> 8) & 0xff) / 255.0f,
            (value & 0xff) / 255.0f, 1.0f};
}

inline constexpr auto primary = rgb(0xFB923C);
inline constexpr auto orangeHi = rgb(0xFDBA74);
inline constexpr auto orangeInk = rgb(0xC2410C);
inline constexpr auto orangeMist = rgb(0x431D0D);
inline constexpr auto night = rgb(0x141313);
inline constexpr auto ink = rgb(0x1C1917);
inline constexpr auto surface = rgb(0x242120);
inline constexpr auto elev = rgb(0x2E2925);
inline constexpr auto well = rgb(0x171514);
inline constexpr auto line = rgb(0x3B332E);
inline constexpr auto rim = rgb(0x685950);
inline constexpr auto txtPri = rgb(0xF5F7FA);
inline constexpr auto txtSec = rgb(0xA8A29E);

// 保留旧色板专用色值，供已有接入方引用。
inline constexpr auto cyan = rgb(0x00B5D4);
inline constexpr auto cyanInk = rgb(0x006F85);
inline constexpr auto cyanMist = rgb(0xD7F5F9);
inline constexpr auto ivory = rgb(0xF1EBE5);
inline constexpr auto paper = rgb(0xFBF8F5);
inline constexpr auto orange = primary;
inline constexpr auto muted = txtSec;

struct Colors {
    UiColor canvas, pane, card, field, line, rim;
    UiColor text, muted, primary, hover, accent, edge, tint;
};

// 返回当前主题配色，供宿主的自定义容器与文字使用。
const Colors& colors();

}  // namespace palette

// 在 UI 线程调用。控件返回 Core UI 句柄，可直接传给 ui_widget_* 接口。
// 在首次显示前调用 wndstyl，以启用键盘导航及受支持的无边框 Acrylic。
void wndstyl(UiWindow window);
// 切换 Core UI 进程主题并更新指定窗口的原生标题栏及现有控件。
void wndstyl(UiWindow window, UiThemeMode mode);
void enbl(UiWidget widget, bool enabled);
UiWidget crd();
UiWidget bttn(const wchar_t* text, bool primary = false);
UiWidget navbtn(const wchar_t* text, const wchar_t* glyph);
UiWidget navsvg(const wchar_t* text, const char* svg);
void navsel(UiWidget widget, bool selected);
UiWidget txtin(const wchar_t* placeholder);
UiWidget tggl(const wchar_t* text);
UiWidget chck(const wchar_t* text);
UiWidget stts(const wchar_t* text, bool warning = false);

}  // namespace iwmeiui
