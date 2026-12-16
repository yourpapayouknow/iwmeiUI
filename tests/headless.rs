// Render and drive public controls without creating a desktop window.
mod support;
use slint::platform::{PointerEventButton, WindowEvent};
use slint::{ComponentHandle, LogicalPosition, PhysicalSize, Rgb8Pixel, SharedPixelBuffer};

slint::slint! {
    import { Theme, PillButton, Segment, SeekBar, Switch, CheckRow } from "../ui/iwmeiui.slint";
    export { Theme }
    export component Probe inherits Window {
        width: 320px; height: 240px;
        background: Theme.bg;
        in-out property <bool> controls-enabled: true;
        in-out property <float> maximum: 100;
        in-out property <float> last-value: 0;
        in-out property <int> commits: 0;
        in-out property <int> changes: 0;
        in-out property <int> hits: 0;
        in-out property <int> selected: 0;
        in-out property <bool> checked: false;
        PillButton {
            x: 16px; y: 12px; width: 96px; height: 32px;
            text: "Apply"; kind: 2; enabled: root.controls-enabled;
            clicked => { root.hits += 1; }
        }
        Segment {
            x: 20px; y: 60px; width: 280px;
            labels: ["A", "B", "C", "D"]; selected: root.selected; enabled: root.controls-enabled;
            picked(i) => { root.selected = i; }
        }
        SeekBar {
            x: 20px; y: 106px; width: 200px; enabled: root.controls-enabled;
            value: root.last-value; maximum: root.maximum;
            changed(value, done) => {
                root.last-value = value;
                root.changes += 1;
                if done { root.commits += 1; }
            }
        }
        Switch {
            x: 20px; y: 148px; label: "Toggle";
            checked: root.checked; enabled: root.controls-enabled;
            toggled => { root.checked = !root.checked; }
        }
        CheckRow {
            x: 20px; y: 184px; width: 280px; label: "Check";
            checked: root.checked; enabled: root.controls-enabled;
            toggled => { root.checked = !root.checked; }
        }
    }
}

#[test]
fn public_controls_obey_pointer_input_and_theme() {
    let window = support::window();
    let ui = Probe::new().unwrap();
    window.set_size(PhysicalSize::new(320, 240));
    ui.show().unwrap();
    let mut pixels = SharedPixelBuffer::<Rgb8Pixel>::new(320, 240);
    for (mode, background) in [
        (1, [241, 235, 229]),
        (2, [32, 39, 44]),
        (1, [241, 235, 229]),
    ] {
        ui.global::<Theme>().set_mode(mode);
        window.request_redraw();
        assert!(window.draw_if_needed(|r| {
            r.render(pixels.make_mut_slice(), 320);
        }));
        assert_eq!(&pixels.as_bytes()[..3], &background);
        assert!(pixels.as_slice().contains(&Rgb8Pixel::new(255, 146, 91)));
    }

    let click = |x: f32, y: f32| {
        let position = LogicalPosition::new(x, y);
        let button = PointerEventButton::Left;
        window.dispatch_event(WindowEvent::PointerMoved { position });
        window.dispatch_event(WindowEvent::PointerPressed { position, button });
        window.dispatch_event(WindowEvent::PointerReleased { position, button });
    };
    click(54., 26.);
    assert_eq!(ui.get_hits(), 1);
    click(266., 72.);
    assert_eq!(ui.get_selected(), 3);
    click(30., 158.);
    assert!(ui.get_checked());
    click(41., 199.);
    assert!(!ui.get_checked());

    window.dispatch_event(WindowEvent::PointerMoved {
        position: LogicalPosition::new(85., 115.),
    });
    assert_eq!(ui.get_changes(), 0, "hover must not seek");
    click(170., 115.);
    assert!((ui.get_last_value() - 75.).abs() < 0.01);
    assert_eq!(ui.get_commits(), 1);
    let changes = ui.get_changes();
    ui.set_maximum(0.);
    click(50., 115.);
    assert_eq!(ui.get_changes(), changes, "nonpositive ranges are inert");
    ui.set_maximum(100.);
    ui.set_controls_enabled(false);
    click(54., 26.);
    click(47., 72.);
    click(90., 115.);
    click(30., 158.);
    assert!(!ui.get_checked());
    click(41., 199.);
    assert!(!ui.get_checked());
    assert_eq!(ui.get_hits(), 1);
    assert_eq!(ui.get_selected(), 3);
    assert_eq!(ui.get_changes(), changes);
}
