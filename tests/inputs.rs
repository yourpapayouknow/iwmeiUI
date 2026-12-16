// Verify keyboard and pointer behavior through the public Slint module.
mod support;
use slint::platform::{self, Key, PointerEventButton, WindowEvent};
use slint::{ComponentHandle, LogicalPosition, PhysicalSize, SharedString};

slint::slint! {
    import { DialogCard, PillButton, ListRow, MenuRow, SearchField } from "../ui/iwmeiui.slint";
    export component InputProbe inherits Window {
        width: 380px; height: 140px;
        in-out property <bool> interactive: true;
        out property <string> query: field.text;
        out property <bool> searching: field.has-focus;
        in-out property <string> submitted;
        in-out property <int> edits;
        in-out property <int> rows;
        in-out property <int> actions;
        in-out property <int> menus;
        in-out property <bool> confirming;
        public function focus-row() { row.focus(); }
        public function focus-menu() { menu.focus(); }

        field := SearchField {
            x: 10px; y: 10px; width: 360px; enabled: root.interactive;
            accepted(s) => { root.submitted = s; }
            edited(s) => { root.edits += 1; }
        }
        row := ListRow {
            x: 10px; y: 50px; width: 360px; title: "Example";
            enabled: root.interactive; show-action: true;
            clicked => { root.rows += 1; }
            action-clicked => { root.actions += 1; }
        }
        menu := MenuRow {
            x: 10px; y: 102px; width: 140px; height: 27px;
            text: "More"; enabled: root.interactive;
            clicked => { root.menus += 1; }
        }
        if root.confirming : DialogCard {
            title: "Reset"; dismissed => { root.confirming = false; }
            PillButton {
                text: "Cancel"; x: 30px; y: 60px; width: 90px; height: 30px;
                clicked => { root.confirming = false; }
            }
        }
    }
}

#[test]
fn text_entry_and_row_actions_keep_their_focus_and_boundaries() {
    let window = support::window();
    let ui = InputProbe::new().unwrap();
    window.set_size(PhysicalSize::new(380, 140));
    ui.show().unwrap();

    let click = |x: f32, y: f32| {
        let position = LogicalPosition::new(x, y);
        let button = PointerEventButton::Left;
        window.dispatch_event(WindowEvent::PointerMoved { position });
        window.dispatch_event(WindowEvent::PointerPressed { position, button });
        window.dispatch_event(WindowEvent::PointerReleased { position, button });
    };
    let key = |text: SharedString| {
        window.dispatch_event(WindowEvent::KeyPressed { text: text.clone() });
        window.dispatch_event(WindowEvent::KeyReleased { text });
    };
    click(55., 25.);
    assert!(ui.get_searching());
    key("a".into());
    key("音".into());
    key(Key::Return.into());
    assert_eq!(ui.get_submitted(), "a音");
    assert_eq!(ui.get_edits(), 2);
    click(349., 25.);
    assert_eq!(ui.get_query(), "");
    assert!(ui.get_searching());
    assert_eq!(ui.get_edits(), 3);

    ui.set_confirming(true);
    platform::update_timers_and_animations();
    key("z".into());
    assert_eq!(ui.get_query(), "", "dialog leaked input to search field");
    key(Key::Tab.into());
    key(Key::Escape.into());
    assert!(
        !ui.get_confirming(),
        "Escape should dismiss a focused dialog"
    );
    platform::update_timers_and_animations();

    click(145., 72.);
    assert_eq!((ui.get_rows(), ui.get_actions()), (1, 0));
    click(352., 72.);
    assert_eq!((ui.get_rows(), ui.get_actions()), (1, 1));
    ui.invoke_focus_row();
    key(Key::Return.into());
    ui.invoke_focus_menu();
    key(Key::Space.into());
    assert_eq!((ui.get_rows(), ui.get_menus()), (2, 1));

    ui.set_interactive(false);
    click(145., 72.);
    click(352., 72.);
    click(75., 115.);
    key(Key::Space.into());
    assert_eq!((ui.get_rows(), ui.get_actions(), ui.get_menus()), (2, 1, 1));
}
