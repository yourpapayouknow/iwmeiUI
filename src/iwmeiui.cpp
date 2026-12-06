#define IWMEIUI_CORE_INTERNALS
#include "head.h"

namespace iwmeiui {
namespace {

// 将品牌色转换为原生绘制样式所用的颜色。
D2D1_COLOR_F d2d(UiColor color, float opacity = 1.0f) {
    return {color.r, color.g, color.b, color.a * opacity};
}

// 设置透明表面的颜色。
constexpr UiColor alpha(UiColor color, float opacity) {
    color.a = opacity;
    return color;
}

// 将品牌色转换为系统标题栏颜色。
COLORREF winclr(UiColor color) {
    return RGB(color.r * 255 + 0.5f, color.g * 255 + 0.5f, color.b * 255 + 0.5f);
}

// 设置 Core UI 控件的圆角、描边与下缘。
void surf(ui::Widget& widget, UiColor fill, float radius, UiColor border = {}, UiColor lip = {}) {
    widget.bgColor = d2d(fill);
    widget.css.borderRadius = radius;
    widget.css.hasBorderColor = border.a > 0;
    widget.css.borderColor = d2d(border);
    widget.boxShadow = {0, 1, 0, 0, d2d(lip), lip.a > 0};
}

// 设置文字色并保留 Core UI 的宿主覆盖。
void fg(ui::Widget& widget, UiColor color) {
    widget.css.hasFg = true;
    widget.css.fg = d2d(color);
}

// 用同一个回调处理初始、交互及主题切换样式。
template<class Apply>
void tmstyl(UiWidget handle, Apply apply) {
    auto* widget = ui::GetContext().handles.LookupRaw(handle);
    widget->recomputeStyle = [widget, apply](uint32_t) { apply(*widget, palette::colors()); };
    widget->RecomputeStyleNow(widget->CurrentStateBits());
}

// 刷新当前窗口中已有控件的主题。
void rstyle(ui::Widget& widget) {
    if (widget.recomputeStyle) widget.RecomputeStyleNow(widget.CurrentStateBits());
    for (const auto& child : widget.Children()) rstyle(*child);
}

// 设置开关和复选框的共享样式。
void chstyl(UiWidget handle) {
    ui_widget_set_height(handle, 34);
    ui_widget_set_font_size(handle, 14);
    tmstyl(handle, [](ui::Widget& widget, const palette::Colors& colors) {
        fg(widget, colors.text);
        widget.css.hasAccent = true;
        widget.css.accent = d2d(colors.accent);
    });
}

// 绘制 Mirrorage 风格的侧栏导航，沿用原生按钮输入。
class NavBtn final : public ui::ButtonWidget {
public:
    // 保存导航标签和图标并设置行高。
    NavBtn(const wchar_t* text, const wchar_t* glyph, const char* svg)
        : ui::ButtonWidget(text ? text : L""), glyph_(glyph ? glyph : L""), svg_(svg ? svg : "") {
        fixedH = 36;
        css.borderRadius = 8;
    }

    // 在自然宽度中预留图标槽。
    D2D1_SIZE_F SizeHint() const override {
        auto size = ui::ButtonWidget::SizeHint();
        if (fixedW <= 0 && (!svg_.empty() || !glyph_.empty())) size.width += 28;
        return size;
    }

    // 绘制导航面、选中条和图标。
    void OnDraw(ui::Renderer& renderer) override {
        const auto& colors = palette::colors();
        if (selected || hovered || pressed) {
            const auto fill = theme::IsDark() ? colors.card : colors.tint;
            renderer.FillRoundedRect(rect, 8, 8, d2d(fill, pressed ? 0.70f : 0.94f));
        }
        if (selected) {
            renderer.FillRoundedRect({rect.left + 3, rect.top + 8, rect.left + 6, rect.bottom - 8},
                                     1.5f, 1.5f, d2d(colors.accent));
        }
        const float center = (rect.top + rect.bottom) * 0.5f;
        const D2D1_RECT_F iconRect{rect.left + 12, center - 10, rect.left + 32, center + 10};
        const auto iconColor = d2d(selected ? colors.accent : colors.muted);
        if (!svg_.empty()) {
            if (!parsed_) {
                icon_ = renderer.ParseSvgIcon(svg_);
                parsed_ = true;
            }
            renderer.DrawSvgIcon(icon_, iconRect, iconColor);
        } else if (!glyph_.empty()) {
            renderer.DrawIcon(glyph_, iconRect, iconColor, 16);
        }
        const float textOffset = svg_.empty() && glyph_.empty() ? 12 : 40;
        renderer.DrawText(Text(), {rect.left + textOffset, rect.top, rect.right - 12, rect.bottom},
                          d2d(colors.text), 14, DWRITE_TEXT_ALIGNMENT_LEADING);
    }

    bool selected = false;

private:
    std::wstring glyph_;
    std::string svg_;
    ui::SvgIcon icon_{};
    bool parsed_ = false;
};

}  // namespace

// 选择默认深色主题。
void wndstyl(UiWindow window) {
    wndstyl(window, UI_THEME_DARK);
}

// 应用主题及原生亚克力，并刷新现有控件。
void wndstyl(UiWindow window, UiThemeMode mode) {
    if (auto* native = ui::GetContext().GetWindow(window)) {
        native->tabNavigationEnabled_ = true;
        ui_window_set_default_font(window, L"Microsoft YaHei UI");
        if (ui_theme_get_mode() != mode) ui_theme_set_mode(mode);
        const auto& colors = palette::colors();
        ui_theme_set_accent(colors.accent);
        if (auto root = native->Root()) rstyle(*root);
        const HWND hwnd = native->Handle();
        const BOOL dark = theme::IsDark();
        DwmSetWindowAttribute(hwnd, DWMWA_USE_IMMERSIVE_DARK_MODE, &dark, sizeof(dark));
        const bool acrylic = native->EnableAcrylicBackdrop();
        const COLORREF caption = acrylic ? DWMWA_COLOR_NONE : winclr(colors.canvas);
        const COLORREF border = winclr(colors.line);
        const COLORREF text = winclr(colors.text);
        DwmSetWindowAttribute(hwnd, DWMWA_CAPTION_COLOR, &caption, sizeof(caption));
        DwmSetWindowAttribute(hwnd, DWMWA_BORDER_COLOR, &border, sizeof(border));
        DwmSetWindowAttribute(hwnd, DWMWA_TEXT_COLOR, &text, sizeof(text));
        native->Invalidate();
    }
}

// 从 Mirrorage 深色与 iwmeiUI 原始浅色色卡选取当前配色。
const palette::Colors& palette::colors() {
    static constexpr Colors dark{
        alpha(night, 0.42f), alpha(surface, 0.76f), elev, well, line, rim,
        txtPri, txtSec, primary, orangeHi, primary, orangeInk, orangeMist,
    };
    static constexpr auto ink = rgb(0x102F40);
    static constexpr auto edge = rgb(0xA94F27);
    static constexpr auto tint = rgb(0xFFE2D2);
    static constexpr Colors light{
        alpha(ivory, 0.38f), alpha(ivory, 0.32f), paper, ivory, rgb(0xD8CDC4), paper,
        ink, rgb(0x4A6B79), rgb(0xFF925B), tint, edge, edge, tint,
    };
    return theme::IsDark() ? dark : light;
}

// 一起更新交互状态和禁用反馈。
void enbl(UiWidget widget, bool enabled) {
    ui_widget_set_enabled(widget, enabled);
    ui_widget_set_opacity(widget, enabled ? 1.0f : 0.55f);
    auto& context = ui::GetContext();
    if (!enabled) {
        auto* control = context.handles.LookupRaw(widget);
        if (auto* window = context.FindWindowByWidget(control); window && window->focusedWidget_ == control) {
            window->ClearFocus();
        }
    }
    context.InvalidateAllWindows();
}

// 创建带亮顶缘的磨砂卡片。
UiWidget crd() {
    const UiWidget widget = ui_vbox();
    tmstyl(widget, [](ui::Widget& card, const palette::Colors& colors) {
        const bool dark = theme::IsDark();
        surf(card, alpha(colors.card, dark ? 0.92f : 0.65f), 12, colors.line);
        const auto shadow = dark ? palette::night : colors.text;
        card.boxShadows = {
            {0, 4, 0, 3, d2d(shadow, dark ? 0.18f : 0.04f), false},
            {0, 2, 0, 1, d2d(shadow, dark ? 0.30f : 0.10f), false},
            {0, 1.5f, 0, 0, d2d(colors.rim, 0.58f), true},
        };
    });
    ui_widget_set_padding_uniform(widget, 16);
    ui_widget_set_gap(widget, 16);
    return widget;
}

// 创建使用原生事件的胶囊按钮。
UiWidget bttn(const wchar_t* text, bool primary) {
    const UiWidget widget = ui_button(text);
    tmstyl(widget, [primary](ui::Widget& button, const palette::Colors& colors) {
        const bool dark = theme::IsDark();
        const auto fill = primary ? colors.primary : alpha(colors.card, 0.92f);
        const auto hover = primary ? colors.hover : alpha(dark ? colors.rim : colors.field, 0.65f);
        const auto edge = primary ? colors.edge : (dark ? alpha(colors.rim, 0.40f) : colors.line);
        surf(button, button.hovered && !button.pressed ? hover : fill, 18, edge, edge);
        button.boxShadow.offsetY = 1.5f;
        button.boxShadow.set = !button.pressed;
        button.transformY = button.pressed ? 1.0f : 0.0f;
        fg(button, primary && dark ? palette::night : colors.text);
    });
    ui_widget_set_height(widget, 36);
    ui::GetContext().handles.LookupRaw(widget)->minW = 92;
    ui_button_set_font_size(widget, 14);
    return widget;
}

// 创建左对齐的侧栏按钮并使用系统图标字形。
UiWidget navbtn(const wchar_t* text, const wchar_t* glyph) {
    return ui::GetContext().handles.Insert(std::make_shared<NavBtn>(text, glyph, nullptr));
}

// 创建沿用原生按钮交互的 SVG 导航项。
UiWidget navsvg(const wchar_t* text, const char* svg) {
    return ui::GetContext().handles.Insert(std::make_shared<NavBtn>(text, nullptr, svg));
}

// 更新侧栏按钮的选中指示条。
void navsel(UiWidget widget, bool selected) {
    auto& context = ui::GetContext();
    if (auto* button = dynamic_cast<NavBtn*>(context.handles.LookupRaw(widget))) {
        button->selected = selected;
        context.InvalidateAllWindows();
    }
}

// 创建带选区和光标样式的单行输入框。
UiWidget txtin(const wchar_t* placeholder) {
    const UiWidget widget = ui_text_input(placeholder);
    tmstyl(widget, [](ui::Widget& field, const palette::Colors& colors) {
        const bool dark = theme::IsDark();
        const auto focus = dark ? colors.hover : colors.accent;
        surf(field, alpha(colors.field, dark ? 0.78f : 0.60f), 8,
             field.focused_ ? focus : (dark ? colors.line : colors.muted));
        fg(field, colors.text);
        auto& style = field.css;
        style.borderWidth = field.focused_ ? 1.5f : 1.0f;
        style.hasPlaceholderColor = style.hasCaretColor = true;
        style.placeholderColor = d2d(colors.muted);
        style.caretColor = d2d(focus);
        style.hasSelTextBg = style.hasSelTextFg = true;
        style.selTextBg = d2d(colors.tint);
        style.selTextFg = d2d(colors.text);
    });
    ui_widget_set_height(widget, 38);
    ui_widget_set_font_size(widget, 14);
    return widget;
}

// 创建使用主色橙滑道的原生开关。
UiWidget tggl(const wchar_t* text) {
    const UiWidget widget = ui_toggle(text);
    chstyl(widget);
    return widget;
}

// 创建使用主色橙的原生复选框。
UiWidget chck(const wchar_t* text) {
    const UiWidget widget = ui_checkbox(text);
    chstyl(widget);
    return widget;
}

// 创建带状态指示点和文字的提示条。
UiWidget stts(const wchar_t* text, bool warning) {
    const UiWidget widget = ui_hbox();
    tmstyl(widget, [warning](ui::Widget& row, const palette::Colors& colors) {
        surf(row, colors.tint, 8, {}, warning ? colors.edge : UiColor{});
    });
    ui_widget_set_height(widget, 36);
    ui_widget_set_padding(widget, 16, 0, 16, 0);
    ui_widget_set_gap(widget, 8);
    static_cast<ui::HBoxWidget*>(ui::GetContext().handles.LookupRaw(widget))
        ->crossAlign_ = ui::LayoutAlign::Center;

    const UiWidget dot = ui_vbox();
    ui_widget_set_size(dot, 8, 8);
    tmstyl(dot, [warning](ui::Widget& indicator, const palette::Colors& colors) {
        surf(indicator, warning ? colors.primary : (theme::IsDark() ? colors.hover : colors.accent), 4);
    });
    ui_widget_add_child(widget, dot);

    const UiWidget label = ui_label(text);
    ui_label_set_font_size(label, 14);
    tmstyl(label, [warning](ui::Widget& caption, const palette::Colors& colors) {
        fg(caption, theme::IsDark() ? (warning ? colors.primary : colors.hover) : colors.text);
    });
    ui_widget_add_child(widget, label);
    return widget;
}

}  // namespace iwmeiui
