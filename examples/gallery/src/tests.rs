use super::{Gallery, Theme};
use slint::platform::software_renderer::{MinimalSoftwareWindow, RepaintBufferType};
use slint::platform::{self, PointerEventButton, WindowEvent};
use slint::{ComponentHandle, LogicalPosition, PhysicalSize, Rgb8Pixel, SharedPixelBuffer};
use std::rc::Rc;

struct Headless(Rc<MinimalSoftwareWindow>);

impl platform::Platform for Headless {
    fn create_window_adapter(
        &self,
    ) -> Result<Rc<dyn platform::WindowAdapter>, slint::PlatformError> {
        Ok(self.0.clone())
    }
}

#[test]
fn gallery_round_trip() {
    let window = MinimalSoftwareWindow::new(RepaintBufferType::NewBuffer);
    platform::set_platform(Box::new(Headless(window.clone()))).unwrap();
    let ui = Gallery::new().unwrap();
    window.set_size(PhysicalSize::new(656, 410));
    ui.show().unwrap();

    let click = |x, y| {
        let position = LogicalPosition::new(x, y);
        let button = PointerEventButton::Left;
        window.dispatch_event(WindowEvent::PointerMoved { position });
        window.dispatch_event(WindowEvent::PointerPressed { position, button });
        window.dispatch_event(WindowEvent::PointerReleased { position, button });
    };
    let render = || {
        let mut pixels = SharedPixelBuffer::<Rgb8Pixel>::new(656, 410);
        window.request_redraw();
        assert!(window.draw_if_needed(|r| {
            r.render(pixels.make_mut_slice(), 656);
        }));
        pixels
    };

    // Drive the component tree through the same pointer events as a desktop host.
    ui.global::<Theme>().set_mode(1);
    let light = render();
    click(610., 22.);
    assert_eq!(ui.global::<Theme>().get_mode(), 2);
    let dark = render();
    assert_ne!(light.as_bytes(), dark.as_bytes());

    ui.set_query("MON".into());
    render();
    click(92., 121.);
    assert_eq!(
        ui.get_selected_index(),
        2,
        "a filtered row keeps its source index"
    );
    click(463., 159.);
    assert_eq!(ui.get_presses(), 1);
    click(610., 374.);
    assert_eq!(ui.get_selected_index(), 3);
    assert_eq!(ui.get_presses(), 0);
    click(398., 327.);
    assert!(ui.get_scale_percent() < 100);

    click(231., 28.);
    assert_eq!(ui.get_page(), 1);
    render();
    click(238., 87.);
    click(142., 180.);
    click(30., 244.);
    assert!(!ui.get_show_grid());
    assert_eq!(ui.get_style_index(), 1);
    assert!(!ui.get_show_label());

    click(320., 374.);
    assert!(ui.get_confirming());
    render();
    click(610., 374.);
    assert!(!ui.get_confirming(), "outside clicks dismiss the dialog");
    assert_eq!(ui.get_selected_index(), 3, "no click-through to Next");
    click(320., 374.);
    render();
    click(419., 243.);
    assert!(!ui.get_confirming());
    assert_eq!(ui.get_selected_index(), 0);
    assert_eq!(ui.get_scale_percent(), 100);
    assert!(ui.get_query().is_empty());
    assert!(ui.get_show_grid() && ui.get_show_label());
    assert_eq!(ui.get_style_index(), 2);
    assert_eq!(ui.global::<Theme>().get_mode(), 2, "reset keeps the theme");
}
