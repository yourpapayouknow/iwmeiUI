using System.Runtime.InteropServices;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Input;
using Microsoft.UI.Xaml.Media;
using Windows.Graphics;
using Windows.System;
using Windows.UI;

namespace WinUI3Bench;

public partial class App : Application
{
    private Window? window;

    // 加载 WinUI 控件资源。
    public App() => InitializeComponent();

    // 创建功能相当的组件预览。
    protected override void OnLaunched(LaunchActivatedEventArgs args)
    {
        var ink = Brush(0x102f40);
        var muted = Brush(0x4a6b79);
        var night = Brush(0x0a2534);
        var ivory = Brush(0xf1ebe5);
        var paper = Brush(0xfbf8f5);
        var cyan = Brush(0x00b5d4);
        var info = Brush(0xd7f5f9);
        var orange = Brush(0xffe2d2);

        var root = new Grid { Background = ivory, RequestedTheme = ElementTheme.Light };
        root.ColumnDefinitions.Add(new() { Width = new GridLength(224) });
        root.ColumnDefinitions.Add(new() { Width = new GridLength(1, GridUnitType.Star) });
        var rail = new StackPanel { Background = night, Padding = new Thickness(24, 32, 24, 24), Spacing = 16 };
        var pane = new StackPanel { Padding = new Thickness(32, 0, 32, 32), Spacing = 24 };
        Grid.SetColumn(pane, 1);
        root.Children.Add(rail);
        root.Children.Add(pane);

        rail.Children.Add(Label("iwmeiUI", 26, paper));
        rail.Children.Add(Label("Windows 组件库", 12, info));
        var chrome = new Border { Height = 36, Background = ivory };
        pane.Children.Add(chrome);
        pane.Children.Add(Label("组件预览", 26, ink));
        var description = Label("点击左侧分类，或用 Tab 浏览可交互的 Windows 控件。", 14, muted);
        pane.Children.Add(description);

        var pair = new Grid { ColumnSpacing = 16 };
        pair.ColumnDefinitions.Add(new() { Width = new GridLength(1, GridUnitType.Star) });
        pair.ColumnDefinitions.Add(new() { Width = new GridLength(1, GridUnitType.Star) });
        pane.Children.Add(pair);

        var actions = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 8 };
        var primary = new Button { Content = "触发提醒", MinWidth = 112, Height = 40, Background = cyan, Foreground = night, CornerRadius = new(20) };
        var reset = new Button { Content = "恢复默认", MinWidth = 112, Height = 40, Background = paper, Foreground = ink, CornerRadius = new(20) };
        actions.Children.Add(primary);
        actions.Children.Add(reset);
        var buttons = Card("按钮", actions, Label("提醒显示在预览区底部。", 12, muted), ink, paper);
        pair.Children.Add(buttons);

        var input = new TextBox { PlaceholderText = "例如：Windows 工作区", Height = 44, Background = ivory, Foreground = ink, CornerRadius = new(8) };
        var hint = Label("按 Enter 提交预览文本。", 12, muted);
        var field = Card("文本输入", input, hint, ink, paper);
        Grid.SetColumn(field, 1);
        pair.Children.Add(field);

        var options = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 24 };
        var toggle = new ToggleSwitch { IsOn = true, OnContent = "允许触发提醒", OffContent = "允许触发提醒" };
        var check = new CheckBox { Content = "提交后清空输入" };
        options.Children.Add(toggle);
        options.Children.Add(check);
        var choices = Card("选择控件", options, null, ink, paper);
        pane.Children.Add(choices);

        var message = Label("信息 · 组件已就绪", 14, ink);
        var status = new Border { Height = 40, Padding = new(16, 0, 16, 0), CornerRadius = new(8), Background = info, Child = message };
        pane.Children.Add(status);

        // 示例交互与原生展示程序保持相同。
        primary.Click += (_, _) => { status.Background = orange; message.Text = "提醒 · 已触发预览提醒"; };
        reset.Click += (_, _) =>
        {
            input.Text = "";
            hint.Text = "按 Enter 提交预览文本。";
            toggle.IsOn = true;
            check.IsChecked = false;
            status.Background = info;
            message.Text = "信息 · 组件已就绪";
        };
        toggle.Toggled += (_, _) => primary.IsEnabled = toggle.IsOn;
        input.KeyDown += (_, e) =>
        {
            if (e.Key != VirtualKey.Enter) return;
            bool entered = input.Text.Length > 0;
            hint.Text = entered ? "已提交预览文本。" : "请先输入预览文本。";
            if (entered && check.IsChecked == true) input.Text = "";
        };

        string[] names = ["全部组件", "按钮", "文本输入", "选择控件"];
        var navigation = new Button[names.Length];
        for (int index = 0; index < names.Length; index++)
        {
            int selected = index;
            var item = new Button { Content = names[index], Height = 40, HorizontalAlignment = HorizontalAlignment.Stretch,
                Background = index == 0 ? cyan : night, Foreground = index == 0 ? night : paper };
            navigation[index] = item;
            rail.Children.Add(item);
            // 切换可见内容并更新选中项。
            item.Click += (_, _) =>
            {
                pair.Visibility = selected == 3 ? Visibility.Collapsed : Visibility.Visible;
                buttons.Visibility = selected is 0 or 1 ? Visibility.Visible : Visibility.Collapsed;
                field.Visibility = selected is 0 or 2 ? Visibility.Visible : Visibility.Collapsed;
                choices.Visibility = selected is 0 or 3 ? Visibility.Visible : Visibility.Collapsed;
                for (int i = 0; i < navigation.Length; i++)
                {
                    navigation[i].Background = i == selected ? cyan : night;
                    navigation[i].Foreground = i == selected ? night : paper;
                }
                description.Text = selected == 0 ? "点击左侧分类，或用 Tab 浏览可交互的 Windows 控件。" : names[selected];
            };
        }

        window = new Window { Title = "iwmeiUI WinUI 3 Benchmark", Content = root, ExtendsContentIntoTitleBar = true };
        window.SetTitleBar(chrome);
        var hwnd = WinRT.Interop.WindowNative.GetWindowHandle(window);
        float scale = GetDpiForWindow(hwnd) / 96.0f;
        var requested = new SizeInt32((int)(1080 * scale), (int)(620 * scale));
        window.AppWindow.ResizeClient(requested);
        window.Activate();
        // 对齐延伸标题栏之后的实际客户区。
        if (GetClientRect(hwnd, out var bounds) && (bounds.Right != requested.Width || bounds.Bottom != requested.Height))
        {
            var outer = window.AppWindow.Size;
            window.AppWindow.Resize(new SizeInt32(outer.Width + requested.Width - bounds.Right,
                                                 outer.Height + requested.Height - bounds.Bottom));
        }
    }

    // 创建统一字体的文字。
    private static TextBlock Label(string text, double size, Brush color) => new()
    {
        Text = text, FontSize = size, Foreground = color, FontFamily = new FontFamily("Microsoft YaHei UI"),
        VerticalAlignment = VerticalAlignment.Center
    };

    // 将预览内容放进纸白卡片。
    private static Border Card(string title, UIElement content, UIElement? hint, Brush text, Brush background)
    {
        var body = new StackPanel { Spacing = 16 };
        body.Children.Add(Label(title, 18, text));
        body.Children.Add(content);
        if (hint is not null) body.Children.Add(hint);
        return new Border { Padding = new(24), Background = background, CornerRadius = new(16), Child = body };
    }

    // 将十六进制颜色转换为画刷。
    private static SolidColorBrush Brush(uint value) => new(Color.FromArgb(255, (byte)(value >> 16), (byte)(value >> 8), (byte)value));

    [DllImport("user32.dll")]
    private static extern uint GetDpiForWindow(nint hwnd);

    [StructLayout(LayoutKind.Sequential)]
    private struct ClientRect { public int Left, Top, Right, Bottom; }

    [DllImport("user32.dll")]
    private static extern bool GetClientRect(nint hwnd, out ClientRect rect);
}
