// Exercise the window and carousel inputs without a native desktop or app services.
mod support;
use slint::platform::{PointerEventButton, WindowEvent};
use slint::{ComponentHandle, LogicalPosition, PhysicalSize};

slint::slint! {
    import { WindowHeader, CoverFlowView } from "../ui/iwmeiui.slint";

    export component GestureProbe inherits Window {
        width: 360px; height: 320px;
        in-out property <int> section: 0;
        in-out property <int> drags;
        in-out property <int> minimizes;
        in-out property <int> closes;
        in-out property <int> taps;
        in-out property <int> starts;
        in-out property <float> moved;
        in-out property <float> total;
        in-out property <float> wheel;
        in-out property <bool> interactive: true;
        WindowHeader {
            x: 0px; y: 0px; width: parent.width;
            title: "Home"; fallback: "H";
            labels: ["A", "B", "C"];
            selected: root.section;
            show-window-controls: true;
            home-clicked => { root.section = -1; }
            picked(i) => { root.section = i; }
            drag-requested => { root.drags += 1; }
            minimize-requested => { root.minimizes += 1; }
            close-requested => { root.closes += 1; }
        }
        CoverFlowView {
            x: 0px; y: 46px; width: parent.width; height: 274px;
            enabled: root.interactive;
            drag-started => { root.starts += 1; }
            dragged(dx) => { root.moved += dx; }
            drag-ended(dx) => { root.total = dx; }
            clicked(_) => { root.taps += 1; }
            scrolled(dy) => { root.wheel += dy; }
        }
    }
}

#[test]
fn header_and_carousel_keep_clicks_separate_from_drags() {
    let window = support::window();
    let ui = GestureProbe::new().unwrap();
    window.set_size(PhysicalSize::new(360, 320));
    ui.show().unwrap();

    let drag = |x: f32, y: f32, dx: f32| {
        let position = LogicalPosition::new(x, y);
        let button = PointerEventButton::Left;
        window.dispatch_event(WindowEvent::PointerMoved { position });
        window.dispatch_event(WindowEvent::PointerPressed { position, button });
        for factor in [0.5, 1.0] {
            window.dispatch_event(WindowEvent::PointerMoved {
                position: LogicalPosition::new(x + dx * factor, y),
            });
        }
        window.dispatch_event(WindowEvent::PointerReleased {
            position: LogicalPosition::new(x + dx, y),
            button,
        });
    };

    drag(36., 20., 12.);
    assert_eq!(ui.get_drags(), 1);
    assert_eq!(ui.get_section(), 0);
    drag(36., 20., 0.);
    assert_eq!(ui.get_section(), -1);
    drag(273., 25., 0.);
    assert_eq!(ui.get_section(), 2);
    drag(324., 25., 0.);
    drag(348., 25., 0.);
    assert_eq!((ui.get_minimizes(), ui.get_closes()), (1, 1));

    drag(155., 150., -36.);
    assert_eq!((ui.get_starts(), ui.get_taps()), (1, 0));
    assert_eq!((ui.get_moved(), ui.get_total()), (-36., -36.));
    drag(155., 150., 1.);
    assert_eq!(ui.get_taps(), 1);
    window.dispatch_event(WindowEvent::PointerScrolled {
        position: LogicalPosition::new(155., 150.),
        delta_x: 0.,
        delta_y: 48.,
    });
    assert_eq!(ui.get_wheel(), 48.);
    ui.set_interactive(false);
    drag(155., 150., 6.);
    assert_eq!(ui.get_starts(), 2);
}
