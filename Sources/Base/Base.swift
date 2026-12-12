// SwiftUI对照界面
@_exported import Scene
import SwiftUI

@MainActor public final class Base: Sample, ObservableObject {
    @Published fileprivate var model = Model()
    public lazy var root: NSView = NSHostingView(rootView: Panel(store: self))
    public init() {}
    // 更新同一场景
    public func apply(_ next: Model) {
        if model.light != next.light || root.window?.appearance == nil {
            root.window?.appearance = NSAppearance(named: next.light ? .aqua : .darkAqua)
            if let window = root.window { (next.light ? Theme.light : Theme.dark).bckdrp(window) }
        }
        model = next
    }
}

private struct Panel: View {
    @ObservedObject var store: Base
    private var m: Model { store.model }
    private var t: Theme { m.light ? .light : .dark }

    // 绘制导航项
    private func nav(_ title: String, _ settings: Bool) -> some View {
        let on = m.settings == settings
        return Button { store.model.settings = settings } label: {
            HStack(spacing: 10) {
                if let img = Icons.img(settings) {
                    Image(nsImage: img).resizable().frame(width: 18, height: 18)
                        .foregroundStyle(Color(nsColor: on ? t.accent : t.muted))
                }
                Text(title).foregroundStyle(Color(nsColor: on ? t.text : t.muted))
                Spacer()
            }.padding(.horizontal, 14).frame(width: 208, height: 36)
                .background(on ? Color(nsColor: m.light ? t.tint : t.card) : .clear, in: RoundedRectangle(cornerRadius: 8))
                .overlay(alignment: .leading) {
                    if on { Capsule().fill(Color(nsColor: t.accent)).frame(width: 4, height: 20) }
                }
        }
    }

    // 共用按钮样式
    private func btn(_ title: String, _ main: Bool = false, _ width: CGFloat = 96,
                     _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).frame(width: width, height: 34.5)
                .foregroundStyle(Color(nsColor: main ? Theme.dark.canvas : t.text))
                .background(Color(nsColor: main ? t.primary : t.card.withAlphaComponent(0.92)), in: Capsule())
                .overlay(Capsule().stroke(Color(nsColor: main ? t.primary : t.rim)))
                .shadow(color: Color(nsColor: main ? t.edge : t.line), radius: 0, y: 1.5)
        }.frame(height: 36)
    }

    // 绘制两个选择控件
    private func choice(_ title: String, _ value: Binding<Bool>, _ toggle: Bool) -> some View {
        Button { value.wrappedValue.toggle() } label: {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: toggle ? 10 : 4)
                    .fill(Color(nsColor: value.wrappedValue ? t.accent : t.field))
                    .overlay(RoundedRectangle(cornerRadius: toggle ? 10 : 4).stroke(Color(nsColor: t.rim)))
                    .frame(width: toggle ? 36 : 20, height: 20)
                    .overlay {
                        if toggle { Circle().fill(.white).frame(width: 16).offset(x: value.wrappedValue ? 8 : -8) }
                        else if value.wrappedValue { Text("✓").foregroundStyle(m.light ? Color.white : .black) }
                    }
                Text(title)
            }.frame(width: 132, height: 34, alignment: .leading)
        }
    }

    // 排列操作与反馈
    private var controls: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                choice("自动同步", $store.model.enabled, true)
                choice("保留历史", $store.model.checked, false)
            }.padding(.top, 8)
            HStack(spacing: 8) {
                btn("应用", true) { store.model.warning.toggle() }
                btn("重置") { var next = Model(); next.light = m.light; store.apply(next) }
            }.padding(.top, 14)
            HStack(spacing: 8) {
                Circle().frame(width: 8, height: 8)
                Text(m.warning ? "请确认更改" : "已就绪")
                Spacer()
            }.padding(.horizontal, 12).frame(height: 36)
                .foregroundStyle(Color(nsColor: m.light ? t.text : (m.warning ? t.primary : t.hover)))
                .background(Color(nsColor: t.tint), in: RoundedRectangle(cornerRadius: 8))
                .shadow(color: m.warning ? Color(nsColor: t.edge) : .clear, radius: 0, y: 1)
                .padding(.top, 20)
        }
    }

    // 复现同尺寸标题、卡片与输入页
    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 8) {
                nav("常规", false)
                nav("输入", true)
                Spacer()
            }.padding(.top, 32).frame(width: 240)
            VStack(spacing: 24) {
                HStack {
                    Text("偏好设置").font(.system(size: 22, weight: .bold))
                    Spacer()
                    btn(m.light ? "深色模式" : "浅色模式", false, 112) {
                        var next = m
                        next.light.toggle()
                        store.apply(next)
                    }
                }
                VStack(alignment: .leading, spacing: 0) {
                    Text(m.settings ? "基本信息" : "工作区").bold().frame(height: 20)
                    if m.settings {
                        TextField("项目名称", text: $store.model.text)
                            .textFieldStyle(.plain).padding(.horizontal, 12).frame(height: 38)
                            .background(Color(nsColor: t.inset), in: RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(nsColor: m.light ? t.muted : t.line)))
                            .padding(.top, 12)
                    } else { controls }
                }.padding(16).frame(maxWidth: .infinity, alignment: .leading)
                    .frame(height: m.settings ? 108 : 208, alignment: .top)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: t.frost))
                        .shadow(color: Color(nsColor: t.shade).opacity(t.far), radius: 3, y: 4)
                        .shadow(color: Color(nsColor: t.shade).opacity(t.near), radius: 1, y: 2))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(nsColor: t.line)))
                    .overlay(alignment: .top) {
                        Rectangle().fill(Color(nsColor: t.lip)).frame(height: 1.5).padding(.horizontal, 12).padding(.top, 1)
                    }
                Spacer()
            }.padding(.horizontal, 36).padding(.top, 28)
                .background(Color(nsColor: t.panel))
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(Color(nsColor: t.text))
            .font(.system(size: 14)).buttonStyle(.plain)
            .background(Color(nsColor: t.wash))
    }
}
