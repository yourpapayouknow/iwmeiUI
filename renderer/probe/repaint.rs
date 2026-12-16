//! Headless regression based on KoDogMusic's text-cache test (MIT; see LICENSES).
use slint::platform::{
    self, Platform, WindowAdapter, WindowEvent,
    software_renderer::{MinimalSoftwareWindow, RepaintBufferType},
};
use slint::{ComponentHandle, PhysicalSize, PlatformError, Rgb8Pixel, SharedPixelBuffer};
use std::rc::Rc;

struct Headless(Rc<MinimalSoftwareWindow>);

impl Platform for Headless {
    fn create_window_adapter(&self) -> Result<Rc<dyn WindowAdapter>, PlatformError> {
        Ok(self.0.clone())
    }
}

slint::slint! {
    export component Fixture inherits Window {
        in property <string> label: "0123";
        in property <bool> inverted: false;
        background: root.inverted ? black : white;
        Text {
            x: 12px; y: 8px; width: 120px; height: 30px;
            text: root.label;
            font-size: 14px;
            color: root.inverted ? white : black;
        }
    }
}

fn fixture() -> (Rc<MinimalSoftwareWindow>, Fixture) {
    let window = MinimalSoftwareWindow::new(RepaintBufferType::ReusedBuffer);
    platform::set_platform(Box::new(Headless(window.clone()))).unwrap();
    let ui = Fixture::new().unwrap();
    window.set_size(PhysicalSize::new(160, 60));
    ui.show().unwrap();
    (window, ui)
}

#[test]
fn eviction_preserves_text_dependency() {
    let (window, ui) = fixture();
    let mut pixels = SharedPixelBuffer::<Rgb8Pixel>::new(160, 60);
    for inverted in [false, true, false] {
        ui.set_inverted(inverted);
        assert!(window.draw_if_needed(|r| {
            r.render(pixels.make_mut_slice(), 160);
            r.text_layout_cache().clear_all();
        }));
    }
    let before = pixels.clone();
    ui.set_label("3210".into());
    assert!(window.draw_if_needed(|r| {
        r.render(pixels.make_mut_slice(), 160);
    }));
    assert!(
        pixels.as_bytes() != before.as_bytes(),
        "stale glyphs after eviction"
    );
}

#[test]
fn physical_resize_repaints_backing_store() {
    let (window, ui) = fixture();
    ui.set_label("窗口 Window".into());
    for scale in [1.0, 2.0, 1.0] {
        window.dispatch_event(WindowEvent::ScaleFactorChanged {
            scale_factor: scale,
        });
        let size = PhysicalSize::new(160 * scale as u32, 60 * scale as u32);
        window.set_size(size);
        // An OS resize schedules paint; MinimalSoftwareWindow has no OS event loop.
        window.request_redraw();
        let mut pixels = SharedPixelBuffer::<Rgb8Pixel>::new(size.width, size.height);
        assert!(window.draw_if_needed(|r| {
            let region = r.render(pixels.make_mut_slice(), size.width as usize);
            assert_eq!(region.bounding_box_size(), size);
        }));
        assert_eq!(&pixels.as_bytes()[..3], &[255; 3]);
        assert!(pixels.as_bytes().iter().any(|&value| value < 255));
    }
}
