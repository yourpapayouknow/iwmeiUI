#define IWMEIUI_CORE_INTERNALS
#include "head.h"

namespace iwmeiui {
namespace {

// 将品牌色转换为原生绘制样式所用的颜色。
D2D1_COLOR_F d2d(UiColor color, float opacity = 1.0f) {
    return {color.r, color.g, color.b, color.a * opacity};
}

// 设置透明表面的颜色。
UiColor alpha(UiColor color, float opacity) {
    color.a = opacity;
    return color;
}

// 将品牌色转换为系统标题栏颜色。
COLORREF winclr(UiColor color) {
    return RGB(color.r * 255 + 0.5f, color.g * 255 + 0.5f, color.b * 255 + 0.5f);
}

// 设置 Core UI 控件的圆角、描边与下缘。
ui::Widget& surf(UiWidget handle, UiColor fill, float radius, UiColor border = {}, UiColor lip = {}) {
    ui::Widget& widget = *ui::GetContext().handles.LookupRaw(handle);
    widget.bgColor = d2d(fill);
    widget.css.borderRadius = radius;
    widget.css.hasBorderColor = border.a > 0;
    widget.css.borderColor = d2d(border);
    widget.boxShadow = {0, 1, 0, 0, d2d(lip), lip.a > 0};
    return widget;
}

// 设置开关和复选框的共享样式。
void chstyl(UiWidget handle) {
    ui_widget_set_height(handle, 34);
    ui_widget_set_font_size(handle, 14);
    ui_widget_set_text_color(handle, palette::txtPri);
    auto& style = ui::GetContext().handles.LookupRaw(handle)->css;
    style.hasAccent = true;
    style.accent = d2d(palette::primary);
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
        if (selected || hovered || pressed) {
            renderer.FillRoundedRect(rect, 8, 8, d2d(palette::elev, pressed ? 0.70f : 0.94f));
        }
        if (selected) {
            renderer.FillRoundedRect({rect.left + 3, rect.top + 8, rect.left + 6, rect.bottom - 8},
                                     1.5f, 1.5f, d2d(palette::primary));
        }
        const float center = (rect.top + rect.bottom) * 0.5f;
        const D2D1_RECT_F iconRect{rect.left + 12, center - 10, rect.left + 32, center + 10};
        const auto iconColor = d2d(selected ? palette::primary : palette::txtSec);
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
                          d2d(palette::txtPri), 14, DWRITE_TEXT_ALIGNMENT_LEADING);
    }

    bool selected = false;

private:
    std::wstring glyph_;
    std::string svg_;
    ui::SvgIcon icon_{};
    bool parsed_ = false;
};

}  // namespace

// 为宿主设置深色主题、键盘焦点和原生亚克力。
void wndstyl(UiWindow window) {
    if (auto* native = ui::GetContext().GetWindow(window)) {
        native->tabNavigationEnabled_ = true;
        ui_window_set_default_font(window, L"Microsoft YaHei UI");
        if (ui_theme_get_mode() != UI_THEME_DARK) ui_theme_set_mode(UI_THEME_DARK);
        ui_theme_set_accent(palette::primary);
        const HWND hwnd = native->Handle();
        const BOOL dark = TRUE;
        DwmSetWindowAttribute(hwnd, DWMWA_USE_IMMERSIVE_DARK_MODE, &dark, sizeof(dark));
        const bool acrylic = native->EnableAcrylicBackdrop();
        const COLORREF caption = acrylic ? DWMWA_COLOR_NONE : winclr(palette::night);
        const COLORREF border = winclr(palette::line);
        const COLORREF text = winclr(palette::txtPri);
        DwmSetWindowAttribute(hwnd, DWMWA_CAPTION_COLOR, &caption, sizeof(caption));
        DwmSetWindowAttribute(hwnd, DWMWA_BORDER_COLOR, &border, sizeof(border));
        DwmSetWindowAttribute(hwnd, DWMWA_TEXT_COLOR, &text, sizeof(text));
    }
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

// 创建带亮顶缘的深色磨砂卡片。
UiWidget crd() {
    const UiWidget widget = ui_vbox();
    auto& card = surf(widget, alpha(palette::elev, 0.92f), 12, palette::line);
    // 设置近远投影和内侧亮顶缘。
    card.boxShadows = {
        {0, 4, 0, 3, d2d(palette::night, 0.18f), false},
        {0, 2, 0, 1, d2d(palette::night, 0.30f), false},
        {0, 1.5f, 0, 0, d2d(palette::rim, 0.58f), true},
    };
    ui_widget_set_padding_uniform(widget, 16);
    ui_widget_set_gap(widget, 16);
    return widget;
}

// 创建使用原生事件的胶囊按钮。
UiWidget bttn(const wchar_t* text, bool primary) {
    const UiWidget widget = ui_button(text);
    const auto fill = primary ? palette::primary : alpha(palette::elev, 0.92f);
    const auto hover = primary ? palette::orangeHi : alpha(palette::rim, 0.65f);
    const auto edge = primary ? palette::orangeInk : alpha(palette::rim, 0.40f);
    auto* button = &surf(widget, fill, 18, edge, edge);
    ui_widget_set_height(widget, 36);
    button->minW = 92;
    button->boxShadow.offsetY = 1.5f;
    // 按下时下移按钮面并收起下缘。
    button->recomputeStyle = [button, fill, hover](uint32_t) {
        button->bgColor = d2d(button->hovered && !button->pressed ? hover : fill);
        button->boxShadow.set = !button->pressed;
        button->transformY = button->pressed ? 1.0f : 0.0f;
    };
    ui_button_set_font_size(widget, 14);
    ui_button_set_text_color(widget, primary ? palette::night : palette::txtPri);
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
    auto* field = &surf(widget, alpha(palette::well, 0.78f), 8, palette::line);
    ui_widget_set_height(widget, 38);
    ui_widget_set_font_size(widget, 14);
    ui_widget_set_text_color(widget, palette::txtPri);
    auto& style = field->css;
    style.borderWidth = 1;
    style.hasPlaceholderColor = style.hasCaretColor = true;
    style.placeholderColor = d2d(palette::txtSec);
    style.caretColor = d2d(palette::orangeHi);
    style.hasSelTextBg = style.hasSelTextFg = true;
    style.selTextBg = d2d(palette::orangeMist);
    style.selTextFg = d2d(palette::txtPri);
    // 通过原生焦点状态更新输入框描边。
    field->recomputeStyle = [field](uint32_t) {
        field->css.borderWidth = field->focused_ ? 1.5f : 1.0f;
        field->css.borderColor = d2d(field->focused_ ? palette::orangeHi : palette::line);
    };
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
    surf(widget, palette::orangeMist, 8, {},
         warning ? palette::orangeInk : UiColor{});
    ui_widget_set_height(widget, 36);
    ui_widget_set_padding(widget, 16, 0, 16, 0);
    ui_widget_set_gap(widget, 8);
    static_cast<ui::HBoxWidget*>(ui::GetContext().handles.LookupRaw(widget))
        ->crossAlign_ = ui::LayoutAlign::Center;

    const UiWidget dot = ui_vbox();
    ui_widget_set_size(dot, 8, 8);
    surf(dot, warning ? palette::primary : palette::orangeHi, 4);
    ui_widget_add_child(widget, dot);

    const UiWidget label = ui_label(text);
    ui_label_set_font_size(label, 14);
    ui_label_set_text_color(label, warning ? palette::primary : palette::orangeHi);
    ui_widget_add_child(widget, label);
    return widget;
}

}  // namespace iwmeiui
