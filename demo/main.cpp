#include "head.h"

namespace {

using namespace iwmeiui;

constexpr const wchar_t* tabs[] = {L"全部组件", L"按钮与反馈", L"文本输入", L"选择控件"};
constexpr const char* navIcons[] = {ico::kGridAll, ico::kNotif, ico::kEdit, ico::kTune};

struct Gallery {
    UiWindow window = 0;
    UiWidget root = 0;
    UiWidget pane = 0;
    UiWidget chrome = 0;
    UiWidget title = 0;
    UiWidget themeButton = 0;
    UiWidget keyboardHint = 0;
    UiWidget navigation[4]{};
    UiWidget cards[3]{};
    UiWidget cardTitles[3]{};
    int section = -1;
    UiWidget pair = 0;
    UiWidget primary = 0;
    UiWidget reset = 0;
    UiWidget input = 0;
    UiWidget inputHint = 0;
    UiWidget toggle = 0;
    UiWidget check = 0;
    UiWidget info = 0;
    UiWidget warning = 0;
};

// 将指定字号的文本添加到容器。
UiWidget lbl(UiWidget parent, const wchar_t* text, float size, bool bold = false) {
    const UiWidget label = ui_label(text);
    ui_label_set_font_size(label, size);
    ui_label_set_bold(label, bold);
    ui_widget_add_child(parent, label);
    return label;
}

// 更新展示窗口自身的背景、文字色和切换提示。
void palset(const Gallery& gallery) {
    const auto& colors = palette::colors();
    ui_widget_set_bg_color(gallery.root, colors.canvas);
    ui_widget_set_bg_color(gallery.pane, colors.pane);
    ui_label_set_text_color(gallery.title, colors.text);
    for (const auto title : gallery.cardTitles) ui_label_set_text_color(title, colors.text);
    const bool dark = ui_theme_get_mode() == UI_THEME_DARK;
    ui_label_set_text_color(gallery.keyboardHint, dark ? colors.muted : colors.text);
    ui_label_set_text_color(gallery.inputHint, colors.muted);
    ui_widget_set_tooltip(gallery.themeButton, dark ? L"切换到浅色模式" : L"切换到深色模式");
}

// 更新右侧可见的控件与左侧选中状态。
void slct(Gallery& gallery, int section) {
    if (gallery.section == section) return;
    if (gallery.section >= 0) navsel(gallery.navigation[gallery.section], false);
    navsel(gallery.navigation[section], true);
    gallery.section = section;
    for (int i = 0; i < 3; ++i) {
        ui_widget_set_visible(gallery.cards[i], section == 0 || section == i + 1);
    }
    ui_widget_set_width(gallery.cards[1], section == 0 ? 328 : 0);
    ui_widget_set_expand(gallery.cards[1], section != 0);
    ui_widget_set_visible(gallery.pair, section != 3);
}

// 切换信息与提醒两种状态。
void shwst(Gallery& gallery, bool warning) {
    ui_widget_set_visible(gallery.info, !warning);
    ui_widget_set_visible(gallery.warning, warning);
}

// 恢复各组件的初始状态。
void rset(Gallery& gallery) {
    ui_text_input_set_text(gallery.input, L"");
    ui_label_set_text(gallery.inputHint, L"按 Enter 提交预览文本。");
    ui_toggle_set_on_immediate(gallery.toggle, 1);
    ui_checkbox_set_checked(gallery.check, 0);
    enbl(gallery.primary, true);
    shwst(gallery, false);
}

// 构建组件展示窗口。
UiWidget bld(Gallery& gallery) {
    const UiWidget root = ui_vbox();
    gallery.root = root;
    ui_widget_set_gap(root, 0);

    // 标题栏横跨侧栏与内容区，并保留原生拖动和窗口按钮。
    gallery.chrome = ui_titlebar(L"iwmeiUI");
    ui_titlebar_show_icon(gallery.chrome, 0);
    ui_titlebar_set_bg_color(gallery.chrome, {0, 0, 0, 0});
    ui_widget_set_height(gallery.chrome, 48);
    ui_widget_set_tooltip(ui_widget_find_by_id(gallery.chrome, "_caption_min"), L"最小化");
    ui_widget_set_tooltip(ui_widget_find_by_id(gallery.chrome, "_caption_max"), L"最大化或还原");
    ui_widget_set_tooltip(ui_widget_find_by_id(gallery.chrome, "_caption_close"), L"关闭");
    ui_widget_add_child(root, gallery.chrome);

    const UiWidget split = ui_hbox();
    ui_widget_set_expand(split, 1);
    ui_widget_set_gap(split, 0);
    ui_widget_add_child(root, split);

    const UiWidget sidebar = ui_vbox();
    ui_widget_set_width(sidebar, 240);
    ui_widget_set_padding(sidebar, 16, 16, 16, 16);
    ui_widget_set_gap(sidebar, 8);
    ui_widget_add_child(split, sidebar);

    for (int i = 0; i < 4; ++i) {
        const UiWidget nav = navsvg(tabs[i], navIcons[i]);
        gallery.navigation[i] = nav;
        ui_widget_add_child(sidebar, nav);
        // 将原生按钮事件映射到对应分类。
        ui_widget_on_click(nav, [](UiWidget clicked, void* data) {
            auto& state = *static_cast<Gallery*>(data);
            for (int index = 0; index < 4; ++index) {
                if (state.navigation[index] == clicked) slct(state, index);
            }
        }, &gallery);
    }
    ui_widget_add_child(sidebar, ui_spacer(0));
    gallery.keyboardHint = lbl(sidebar, L"Tab 切换焦点", 12);

    const UiWidget content = ui_vbox();
    gallery.pane = content;
    ui_widget_set_expand(content, 1);
    ui_widget_set_padding(content, 36, 24, 36, 24);
    ui_widget_set_gap(content, 16);
    ui_widget_add_child(split, content);
    const UiWidget header = ui_hbox();
    ui_widget_add_child(content, header);
    gallery.title = lbl(header, L"组件预览", 22, true);
    ui_widget_set_expand(gallery.title, 1);
    gallery.themeButton = bttn(L"切换主题");
    ui_widget_add_child(header, gallery.themeButton);
    // 保留原有控件实例并切换整个窗口的配色。
    ui_widget_on_click(gallery.themeButton, [](UiWidget, void* data) {
        auto& state = *static_cast<Gallery*>(data);
        const auto mode = ui_theme_get_mode() == UI_THEME_DARK ? UI_THEME_LIGHT : UI_THEME_DARK;
        wndstyl(state.window, mode);
        palset(state);
    }, &gallery);

    gallery.pair = ui_hbox();
    ui_widget_set_gap(gallery.pair, 16);
    ui_widget_add_child(content, gallery.pair);

    // 按钮与输入框并排预览，分类切换时保留控件实例。
    for (int i = 0; i < 3; ++i) {
        gallery.cards[i] = crd();
        ui_widget_set_expand(gallery.cards[i], i == 0);
        ui_widget_add_child(i < 2 ? gallery.pair : content, gallery.cards[i]);
        gallery.cardTitles[i] = lbl(gallery.cards[i], tabs[i + 1], 14, true);
    }

    const UiWidget actions = ui_hbox();
    ui_widget_set_gap(actions, 8);
    gallery.primary = bttn(L"触发提醒", true);
    gallery.reset = bttn(L"恢复默认");
    ui_widget_add_child(actions, gallery.primary);
    ui_widget_add_child(actions, gallery.reset);
    ui_widget_add_child(gallery.cards[0], actions);
    gallery.info = stts(L"信息 · 组件已就绪");
    gallery.warning = stts(L"提醒 · 已触发预览提醒", true);
    ui_widget_add_child(gallery.cards[0], gallery.info);
    ui_widget_add_child(gallery.cards[0], gallery.warning);

    gallery.input = txtin(L"例如：Windows 工作区");
    ui_widget_add_child(gallery.cards[1], gallery.input);
    gallery.inputHint = lbl(gallery.cards[1], L"按 Enter 提交预览文本。", 12);

    const UiWidget choices = ui_hbox();
    ui_widget_set_gap(choices, 24);
    gallery.toggle = tggl(L"允许触发提醒");
    gallery.check = chck(L"提交后清空输入");
    const UiWidget settings[] = {gallery.toggle, gallery.check};
    const wchar_t* hints[] = {L"关闭后禁用提醒按钮。", L"仅在按 Enter 提交时生效。"};
    for (int i = 0; i < 2; ++i) {
        ui_widget_set_expand(settings[i], 1);
        ui_widget_set_tooltip(settings[i], hints[i]);
        ui_widget_add_child(choices, settings[i]);
    }
    ui_widget_add_child(gallery.cards[2], choices);

    // 将各控件事件连接到预览状态。
    ui_widget_on_click(gallery.primary, [](UiWidget, void* data) {
        shwst(*static_cast<Gallery*>(data), true);
    }, &gallery);
    ui_widget_on_click(gallery.reset, [](UiWidget, void* data) {
        rset(*static_cast<Gallery*>(data));
    }, &gallery);
    ui_toggle_on_changed(gallery.toggle, [](UiWidget, int value, void* data) {
        enbl(static_cast<Gallery*>(data)->primary, value != 0);
    }, &gallery);
    ui_widget_on_submit(gallery.input, [](UiWidget input, void* data) {
        const auto& state = *static_cast<Gallery*>(data);
        const bool entered = ui_text_input_get_text(input)[0] != L'\0';
        ui_label_set_text(state.inputHint, entered ? L"已提交预览文本。" : L"请先输入预览文本。");
        if (entered && ui_checkbox_get_checked(state.check)) ui_text_input_set_text(input, L"");
    }, &gallery);

    slct(gallery, 0);
    rset(gallery);
    palset(gallery);
    return root;
}

// 验证自绘外框的拖动、缩放和窗口按钮。
int tstfrm(const Gallery& gallery) {
    const auto hwnd = static_cast<HWND>(ui_window_hwnd(gallery.window));
    if (!hwnd || (GetWindowLongPtrW(hwnd, GWL_STYLE) & WS_CAPTION)) return 21;

    const auto bar = ui_widget_get_rect(gallery.chrome);
    const float scale = GetDpiForWindow(hwnd) / 96.0f;
    POINT point{static_cast<LONG>((bar.left + 16) * scale),
                static_cast<LONG>((bar.top + bar.bottom) * 0.5f * scale)};
    if (!ClientToScreen(hwnd, &point) ||
        SendMessageW(hwnd, WM_NCHITTEST, 0, MAKELPARAM(point.x, point.y)) != HTCAPTION) return 22;
    POINT edge{1, static_cast<LONG>(100 * scale)};
    if (!ClientToScreen(hwnd, &edge) ||
        SendMessageW(hwnd, WM_NCHITTEST, 0, MAKELPARAM(edge.x, edge.y)) != HTLEFT) return 23;

    const auto max = ui_widget_find_by_id(gallery.chrome, "_caption_max");
    const auto min = ui_widget_find_by_id(gallery.chrome, "_caption_min");
    const auto close = ui_widget_find_by_id(gallery.chrome, "_caption_close");
    if (ui_debug_click(gallery.window, max) || !IsZoomed(hwnd)) return 24;
    if (ui_debug_click(gallery.window, max) || IsZoomed(hwnd)) return 25;
    if (ui_debug_click(gallery.window, min) || !IsIconic(hwnd)) return 26;
    ShowWindow(hwnd, SW_RESTORE);
    if (ui_debug_click(gallery.window, close)) return 27;
    ui_debug_pump();
    return IsWindow(hwnd) ? 28 : 0;
}

// 用框架的鼠标和键盘入口验证交互与状态。
int tst(Gallery& gallery) {
    const UiWindow window = gallery.window;
    if (ui_theme_get_mode() != UI_THEME_DARK) return 29;
    const auto nav = ui_widget_get_rect(gallery.navigation[0]);
    const auto field = ui_widget_get_rect(gallery.input);
    if (nav.bottom - nav.top != 36 || field.bottom - field.top != 38) return 30;
    if (ui_debug_click(window, gallery.primary) || !ui_widget_get_visible(gallery.warning)) return 10;

    // 验证双向切换保留输入、分类、勾选与状态提示。
    ui_text_input_set_text(gallery.input, L"保持输入");
    ui_checkbox_set_checked(gallery.check, 1);
    if (ui_debug_click(window, gallery.navigation[2])) return 31;
    if (ui_debug_click(window, gallery.themeButton) || ui_theme_get_mode() != UI_THEME_LIGHT ||
        gallery.section != 2 || !ui_widget_get_visible(gallery.cards[1]) ||
        !ui_widget_get_visible(gallery.warning) || !ui_checkbox_get_checked(gallery.check) ||
        lstrcmpW(ui_text_input_get_text(gallery.input), L"保持输入") != 0) return 32;
    ui_window_focus_widget(window, gallery.themeButton);
    ui_debug_key(window, VK_RETURN);
    if (ui_theme_get_mode() != UI_THEME_DARK || gallery.section != 2 ||
        lstrcmpW(ui_text_input_get_text(gallery.input), L"保持输入") != 0) return 33;
    if (ui_debug_click(window, gallery.navigation[0])) return 34;
    if (ui_debug_click(window, gallery.reset) || ui_widget_get_visible(gallery.warning)) return 11;

    ui_window_focus_widget(window, gallery.primary);
    enbl(gallery.primary, false);
    ui_debug_key(window, VK_RETURN);
    if (ui_widget_get_visible(gallery.warning)) return 20;
    enbl(gallery.primary, true);

    if (ui_debug_click(window, gallery.navigation[3]) || ui_widget_get_visible(gallery.cards[0])) return 12;
    ui_window_focus_widget(window, gallery.toggle);
    ui_debug_key(window, VK_SPACE);
    if (ui_widget_get_enabled(gallery.primary) || ui_widget_get_opacity(gallery.primary) >= 1.0f) return 13;

    ui_debug_key(window, VK_TAB);
    ui_debug_key(window, VK_SPACE);
    if (!ui_checkbox_get_checked(gallery.check)) return 14;

    if (ui_debug_click(window, gallery.navigation[2]) || !ui_widget_get_visible(gallery.cards[1])) return 15;
    ui_window_focus_widget(window, gallery.input);
    ui_debug_type_text(window, L"预览");
    if (lstrcmpW(ui_text_input_get_text(gallery.input), L"预览") != 0) return 16;
    ui_debug_key(window, VK_RETURN);
    if (ui_text_input_get_text(gallery.input)[0] != L'\0') return 17;
    ui_window_focus_widget(window, gallery.navigation[1]);
    ui_debug_key(window, VK_RETURN);
    if (!ui_widget_get_visible(gallery.cards[0])) return 18;
    ui_debug_click(window, gallery.primary);
    if (ui_widget_get_visible(gallery.warning)) return 19;
    return tstfrm(gallery);
}

}  // namespace

// 初始化原生窗口，运行组件展示或自动交互检查。
int WINAPI wWinMain(HINSTANCE, HINSTANCE, PWSTR args, int) {
    if (ui_init() != 0) return 1;

    UiWindowConfig config{};
    config.title = L"iwmeiUI";
    config.width = 1080;
    config.height = 620;
    config.system_frame = 0;
    config.resizable = 1;
    config.skip_animation = 1;
    Gallery gallery;
    gallery.window = ui_window_create(&config);
    if (!gallery.window) {
        ui_shutdown();
        return 2;
    }

    wndstyl(gallery.window);
    ui_window_set_min_size(gallery.window, 900, 580);
    ui_window_set_root(gallery.window, bld(gallery));

    int result = 0;
    if (lstrcmpW(args, L"--self-test") == 0) {
        ui_window_prepare_rt(gallery.window);
        result = tst(gallery);
    } else {
        ui_window_show_immediate(gallery.window);
        result = ui_run();
    }
    ui_shutdown();
    return result;
}
