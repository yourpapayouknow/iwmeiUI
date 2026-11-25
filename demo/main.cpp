#include "head.h"

namespace {

using namespace iwmeiui;

constexpr const wchar_t* tabs[] = {L"全部组件", L"按钮", L"文本输入", L"选择控件"};
constexpr const wchar_t* descriptions[] = {
    L"点击左侧分类，或用 Tab 浏览可交互的 Windows 控件。",
    L"体验主操作、次操作以及禁用反馈。",
    L"输入任意文本，然后按 Enter 查看提交反馈。",
    L"开关和复选框会更新其他示例的行为。"
};

struct Gallery {
    UiWindow window = 0;
    UiWidget navigation[4]{};
    UiWidget cards[3]{};
    UiWidget pair = 0;
    UiWidget description = 0;
    UiWidget primary = 0;
    UiWidget reset = 0;
    UiWidget input = 0;
    UiWidget inputHint = 0;
    UiWidget toggle = 0;
    UiWidget check = 0;
    UiWidget info = 0;
    UiWidget warning = 0;
};

// 将指定字号和颜色的文本添加到容器。
UiWidget lbl(UiWidget parent, const wchar_t* text, float size, UiColor color, bool bold = false) {
    const UiWidget label = ui_label(text);
    ui_label_set_font_size(label, size);
    ui_label_set_text_color(label, color);
    ui_label_set_bold(label, bold);
    ui_widget_add_child(parent, label);
    return label;
}

// 更新右侧可见的控件与左侧选中状态。
void slct(Gallery& gallery, int section) {
    for (int i = 0; i < 4; ++i) {
        const bool selected = section == i;
        ui_widget_set_bg_color(gallery.navigation[i], selected ? palette::cyan : palette::night);
        ui_button_set_text_color(gallery.navigation[i], selected ? palette::night : palette::paper);
    }
    for (int i = 0; i < 3; ++i) {
        ui_widget_set_visible(gallery.cards[i], section == 0 || section == i + 1);
    }
    ui_widget_set_visible(gallery.pair, section != 3);
    ui_label_set_text(gallery.description, descriptions[section]);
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
    const UiWidget root = ui_hbox();
    ui_widget_set_bg_color(root, palette::ivory);
    ui_widget_set_gap(root, 0);

    const UiWidget sidebar = ui_vbox();
    ui_widget_set_width(sidebar, 224);
    ui_widget_set_bg_color(sidebar, palette::night);
    ui_widget_set_padding(sidebar, 24, 32, 24, 24);
    ui_widget_set_gap(sidebar, 16);
    ui_widget_add_child(root, sidebar);

    const UiWidget brand = ui_vbox();
    ui_widget_set_gap(brand, 4);
    lbl(brand, L"iwmeiUI", 26, palette::paper, true);
    lbl(brand, L"Windows 组件库", 12, palette::cyanMist);
    ui_widget_add_child(sidebar, brand);
    ui_widget_add_child(sidebar, ui_spacer(12));

    for (int i = 0; i < 4; ++i) {
        const UiWidget nav = ui_button(tabs[i]);
        gallery.navigation[i] = nav;
        ui_widget_set_height(nav, 40);
        ui_widget_add_child(sidebar, nav);
        // 将原生按钮事件映射到对应分类。
        ui_widget_on_click(nav, [](UiWidget clicked, void* data) {
            auto& state = *static_cast<Gallery*>(data);
            for (int index = 0; index < 4; ++index) {
                if (state.navigation[index] == clicked) slct(state, index);
            }
        }, &gallery);
    }

    const UiWidget content = ui_vbox();
    ui_widget_set_expand(content, 1);
    ui_widget_set_padding_uniform(content, 32);
    ui_widget_set_gap(content, 24);
    ui_widget_add_child(root, content);

    const UiWidget header = ui_vbox();
    ui_widget_set_gap(header, 8);
    lbl(header, L"组件预览", 26, palette::ink, true);
    gallery.description = lbl(header, descriptions[0], 14, palette::muted);
    ui_widget_add_child(content, header);

    gallery.pair = ui_hbox();
    ui_widget_set_gap(gallery.pair, 16);
    ui_widget_add_child(content, gallery.pair);

    // 按钮与输入框并排预览，分类切换时保留控件实例。
    for (int i = 0; i < 3; ++i) {
        gallery.cards[i] = crd();
        ui_widget_set_expand(gallery.cards[i], i < 2);
        ui_widget_add_child(i < 2 ? gallery.pair : content, gallery.cards[i]);
        lbl(gallery.cards[i], tabs[i + 1], 18, palette::ink, true);
    }

    const UiWidget actions = ui_hbox();
    ui_widget_set_gap(actions, 8);
    gallery.primary = bttn(L"触发提醒", true);
    gallery.reset = bttn(L"恢复默认");
    ui_widget_add_child(actions, gallery.primary);
    ui_widget_add_child(actions, gallery.reset);
    ui_widget_add_child(gallery.cards[0], actions);
    lbl(gallery.cards[0], L"提醒显示在预览区底部。", 12, palette::muted);

    gallery.input = txtin(L"例如：Windows 工作区");
    ui_widget_add_child(gallery.cards[1], gallery.input);
    gallery.inputHint = lbl(gallery.cards[1], L"按 Enter 提交预览文本。", 12, palette::muted);

    const UiWidget choices = ui_hbox();
    ui_widget_set_gap(choices, 24);
    gallery.toggle = tggl(L"允许触发提醒");
    gallery.check = chck(L"提交后清空输入");
    ui_widget_set_width(gallery.toggle, 184);
    ui_widget_set_width(gallery.check, 192);
    ui_widget_add_child(choices, gallery.toggle);
    ui_widget_add_child(choices, gallery.check);
    ui_widget_add_child(gallery.cards[2], choices);

    gallery.info = stts(L"信息 · 组件已就绪");
    gallery.warning = stts(L"提醒 · 已触发预览提醒", true);
    ui_widget_add_child(content, gallery.info);
    ui_widget_add_child(content, gallery.warning);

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
    return root;
}

// 用框架的鼠标和键盘入口验证交互与状态。
int tst(Gallery& gallery) {
    const UiWindow window = gallery.window;
    if (ui_debug_click(window, gallery.primary) || !ui_widget_get_visible(gallery.warning)) return 10;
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
    if (ui_debug_click(window, gallery.navigation[1]) || !ui_widget_get_visible(gallery.cards[0])) return 18;
    ui_debug_click(window, gallery.primary);
    if (ui_widget_get_visible(gallery.warning)) return 19;
    return 0;
}

}  // namespace

// 初始化原生窗口，运行组件展示或自动交互检查。
int WINAPI wWinMain(HINSTANCE, HINSTANCE, PWSTR args, int) {
    if (ui_init_with_theme(UI_THEME_LIGHT) != 0) return 1;

    UiWindowConfig config{};
    config.title = L"iwmeiUI";
    config.width = 1080;
    config.height = 620;
    config.system_frame = 1;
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
    ui_window_prepare_rt(gallery.window);
    ui_window_relayout(gallery.window);

    int result = 0;
    if (lstrcmpW(args, L"--self-test") == 0) {
        result = tst(gallery);
    } else {
        ui_window_show_immediate(gallery.window);
        result = ui_run();
    }
    ui_shutdown();
    return result;
}
