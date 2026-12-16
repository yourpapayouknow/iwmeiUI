//! A small, optional software carousel for `CoverFlowView`.
//!
//! Feed straight-alpha RGBA cards; call [`CoverFlow::step`] while animating.
//! Convert the resulting buffer with `slint::Image::from_rgba8` on the UI thread.
//! No player, background timer, image decoder, or native window is created.
//! The caller owns the render schedule and can suspend it when the view is hidden.
//!
//! ```
//! use iwmeiui_coverflow::{Card, CoverFlow};
//! use slint::{Rgba8Pixel, SharedPixelBuffer};
//!
//! let mut pixels = SharedPixelBuffer::<Rgba8Pixel>::new(2, 2);
//! pixels.make_mut_slice().fill(Rgba8Pixel::new(0, 181, 212, 255));
//! let mut flow = CoverFlow::default();
//! flow.set_items(vec![Card::new(pixels)]);
//! let frame = flow.render(360, 274, [241, 235, 229]);
//! let image = slint::Image::from_rgba8(frame); // bind to CoverFlowView.source
//! ```
//!
//! Projection and motion adapted from KoDogMusic, © 2026 yourpapayouknow,
//! under the MIT license (see LICENSES/KoDogMusic.txt in the source tree).

use slint::{Rgba8Pixel, SharedPixelBuffer};

/// An unpremultiplied, square card. Non-square inputs stretch to the card.
#[derive(Clone)]
pub struct Card {
    image: SharedPixelBuffer<Rgba8Pixel>,
    ring: Option<[u8; 3]>,
}

impl Card {
    pub fn new(image: SharedPixelBuffer<Rgba8Pixel>) -> Self {
        Self { image, ring: None }
    }

    /// Add a solid inset outline (e.g., to highlight a selected item).
    pub fn with_ring(mut self, color: [u8; 3]) -> Self {
        self.ring = Some(color);
        self
    }
}

const FRICTION: f32 = 0.72;
const DAMPING: f32 = 0.16;
const EPSILON: f32 = 0.0015;

/// A zero-based selection, damped spring and small visible texture window.
#[derive(Default)]
pub struct CoverFlow {
    cards: Vec<Card>,
    first: usize,
    total: usize,
    anchor: usize,
    position: f32,
    target: f32,
    velocity: f32,
    travel: Option<f32>,
}

impl CoverFlow {
    /// Replace the deck, clamping the current selection if it has shrunk.
    pub fn set_items(&mut self, cards: Vec<Card>) {
        self.set_window(cards.len(), 0, cards);
    }

    /// For large decks, supply only the consecutive visible cards and a margin.
    /// The first card has global index `first`. Unloaded cards draw nothing.
    /// Supplying the next window during a drag does not reset the gesture.
    pub fn set_window(&mut self, total: usize, first: usize, mut cards: Vec<Card>) {
        self.first = first.min(total);
        cards.truncate(total - self.first);
        self.cards = cards;
        if total != self.total {
            self.total = total;
            self.anchor = self.anchor.min(total.saturating_sub(1));
            self.position = self.position.clamp(0.0, total.saturating_sub(1) as f32);
            self.cancel_drag();
        }
    }

    /// Selected index, or nearest target while dragging.
    pub fn index(&self) -> Option<usize> {
        self.total
            .checked_sub(1)
            .map(|last| (self.target.round() as usize).min(last))
    }

    /// Select a card and animate towards it. Indices are clamped.
    pub fn set_target(&mut self, index: usize) {
        self.anchor = index.min(self.total.saturating_sub(1));
        self.cancel_drag();
    }

    /// Immediately center an item, e.g. after loading a large deck.
    pub fn jump_to(&mut self, index: usize) {
        self.set_target(index);
        self.position = self.target;
    }

    pub fn begin_drag(&mut self) {
        if self.total > 0 && self.travel.is_none() {
            self.travel = Some(0.0);
            self.velocity = 0.0;
            self.target = self.position;
        }
    }

    /// Positive moves right. Pass **incremental** displacement and viewport
    /// width in the same units (usually logical pixels from Slint).
    pub fn drag_by(&mut self, dx: f32, viewport_width: f32) {
        let Some(travel) = self.travel.as_mut() else {
            return;
        };
        if !dx.is_finite() || !viewport_width.is_finite() || viewport_width <= 0.0 {
            return;
        }
        *travel += dx.abs();
        let step = (-dx / (96.0 * (viewport_width / 360.0)).max(24.0)).clamp(-4.0, 4.0);
        let max = (self.total - 1) as f32;
        let delta = if (0.0..=max).contains(&(self.target + step)) {
            step
        } else {
            step * 0.2
        };
        self.target = (self.target + delta).clamp(-0.8, max + 0.8);
        self.velocity = self.velocity * 0.4 + step * 0.6;
    }

    /// Return the projected index or `None` for a tap, cancellation or empty deck.
    pub fn end_drag(&mut self, min_travel: f32) -> Option<usize> {
        if self.travel.take()? <= min_travel.max(0.0) {
            self.cancel_drag();
            return None;
        }
        let projected = self.target + (self.velocity * 2.2).clamp(-2.8, 2.8) / (1.0 - FRICTION);
        self.anchor = (projected.round() as usize).min(self.total - 1);
        self.target = self.anchor as f32;
        self.velocity = (self.target - self.position) * (1.0 - FRICTION) * 0.25;
        Some(self.anchor)
    }

    pub fn cancel_drag(&mut self) {
        self.travel = None;
        self.target = self.anchor as f32;
        self.velocity = 0.0;
    }

    pub fn is_active(&self) -> bool {
        self.travel.is_some() || self.target != self.position || self.velocity != 0.0
    }

    /// Advance by elapsed milliseconds. Returns whether the displayed frame changed.
    pub fn step(&mut self, dt_ms: f32) -> bool {
        if !self.is_active() || !dt_ms.is_finite() || dt_ms <= 0.0 {
            return false;
        }
        let dt = dt_ms.clamp(1.0, 50.0) / (1000.0 / 60.0);
        let start = self.position;
        let delta = self.target - start;
        self.velocity *= FRICTION.powf(dt);
        if self.travel.is_some() {
            self.position += delta * (1.0 - (1.0 - FRICTION).powf(dt));
        } else {
            self.position += delta * (1.0 - (1.0 - DAMPING).powf(dt)) + self.velocity * 0.35;
            // At large indices a single f32 step can round to zero before reaching
            // EPSILON. Snap then too, so a hidden stationary timer cannot run forever.
            if self.velocity.abs() <= EPSILON
                && ((self.target - self.position).abs() <= EPSILON || self.position == start)
            {
                self.position = self.target;
                self.velocity = 0.0;
            }
        }
        self.position != start
    }

    /// Render a frame using **physical** pixel dimensions. A 360×274 viewport
    /// reproduces the source geometry; other sizes fit it uniformly.
    pub fn render(
        &self,
        width: u32,
        height: u32,
        background: [u8; 3],
    ) -> SharedPixelBuffer<Rgba8Pixel> {
        let mut frame = SharedPixelBuffer::new(width, height);
        self.render_into(&mut frame, background);
        frame
    }

    /// Draw into a caller-owned buffer to avoid allocations when uniquely owned.
    pub fn render_into(&self, frame: &mut SharedPixelBuffer<Rgba8Pixel>, background: [u8; 3]) {
        let (width, height) = (frame.width(), frame.height());
        if width == 0 || height == 0 {
            return;
        }
        let [r, g, b] = background;
        frame.make_mut_slice().fill(Rgba8Pixel::new(r, g, b, 255));
        // Only ±3.5 cards can contribute. Sort back-to-front without heap allocation.
        let start = ((self.position - 3.5).ceil() as usize).max(self.first);
        let end = ((self.position + 3.5).floor() as usize)
            .saturating_add(1)
            .min(self.first + self.cards.len());
        let mut visible = [0usize; 8];
        let count = end.saturating_sub(start).min(visible.len());
        let order = &mut visible[..count];
        for (index, value) in order.iter_mut().enumerate() {
            *value = start + index;
        }
        let distance = |index: usize| (index as f32 - self.position).abs();
        order.sort_unstable_by(|&a, &b| distance(b).total_cmp(&distance(a)).then(a.cmp(&b)));
        let pixels = frame.make_mut_bytes();
        for &index in order.iter() {
            let card = &self.cards[index - self.first];
            draw_card(
                pixels,
                width,
                height,
                background,
                &card.image,
                index as f32 - self.position,
                card.ring,
            );
        }
    }
}

fn draw_card(
    buffer: &mut [u8],
    buf_w: u32,
    buf_h: u32,
    bg: [u8; 3],
    cover: &SharedPixelBuffer<Rgba8Pixel>,
    diff: f32,
    ring: Option<[u8; 3]>,
) {
    if cover.width() == 0 || cover.height() == 0 || buf_w == 0 || buf_h == 0 {
        return;
    }
    let scale = (buf_w as f32 / 360.0).min(buf_h as f32 / 274.0);
    let center_x = buf_w as f32 * 0.5;
    let center_y = buf_h as f32 * 0.5 - 2.0 * scale;
    let unit_px = 108.0 * scale;
    let focal = 3.2_f32;

    let abs_d = diff.abs();
    let sgn = if diff < 0.0 {
        -1.0
    } else if diff > 0.0 {
        1.0
    } else {
        0.0
    };
    let k = (abs_d / 0.85).min(1.0);
    let smooth = k * k * (3.0 - 2.0 * k);
    let stack = (abs_d - 1.0).max(0.0);

    // Side cards face inward; outer edges are nearer the viewer.
    let theta = sgn * smooth * (52.0_f32).to_radians();
    let wx_center = sgn * (1.02 * smooth + 0.24 * stack);
    let wz_center = 0.90 * smooth + 0.14 * stack;
    let half_w = 1.0 - 0.12 * smooth - 0.03 * stack.min(2.0);
    let shade_factor = (1.0 - 0.15 * smooth - 0.06 * stack).clamp(0.58, 1.0);

    let (sin_t, cos_t) = theta.sin_cos();
    let wx0 = wx_center - half_w * cos_t;
    let wz0 = wz_center + half_w * sin_t;
    let wx1 = wx_center + half_w * cos_t;
    let wz1 = wz_center - half_w * sin_t;

    let inv_z0 = focal / (focal + wz0).max(0.4);
    let inv_z1 = focal / (focal + wz1).max(0.4);
    let x0 = center_x + wx0 * unit_px * inv_z0;
    let x1 = center_x + wx1 * unit_px * inv_z1;
    if x1 <= x0 + 0.5 {
        return;
    }

    let corner_uv = 10.0 / 216.0;
    let dark_bg = bg[0] < 128;

    let orig_w = cover.width() as f32;
    let orig_h = cover.height() as f32;
    let start_x = (x0.floor() as i32).max(0);
    let end_x = (x1.ceil() as i32).min(buf_w as i32 - 1);
    let refl_alpha = (if dark_bg { 0.28 } else { 0.18 }) * (1.0 - 0.12 * stack).clamp(0.45, 1.0);
    let refl_gap = 2.0 * scale;
    let ring_w = (4.0 * scale).max(2.0);
    let card_cx = (x0 + x1) * 0.5;
    let card_w2 = (x1 - x0) * 0.5;

    for sx in start_x..=end_x {
        let p = ((sx as f32 - x0) / (x1 - x0)).clamp(0.0, 1.0);
        let inv_z = inv_z0 * (1.0 - p) + inv_z1 * p;
        let u_norm = ((p * inv_z1) / inv_z.max(1e-4)).clamp(0.0, 1.0);
        let u = (u_norm * (orig_w - 1.0)).clamp(0.0, orig_w - 1.0);

        let half_h = half_w * unit_px * inv_z;
        let cur_yt = center_y - half_h;
        let cur_yb = center_y + half_h;
        let col_h = cur_yb - cur_yt;
        if col_h <= 0.5 {
            continue;
        }

        let start_y = (cur_yt.floor() as i32).max(0);
        let end_y = (cur_yb.ceil() as i32).min(buf_h as i32 - 1);
        let corner_px = corner_uv * col_h;
        let dx_uv = ((u_norm - 0.5).abs() - (0.5 - corner_uv)).max(0.0);

        for sy in start_y..=end_y {
            let ty = ((sy as f32 - cur_yt) / col_h).clamp(0.0, 1.0);
            let dy_uv = ((ty - 0.5).abs() - (0.5 - corner_uv)).max(0.0);
            let edge_cov = if dx_uv > 0.0 && dy_uv > 0.0 {
                let dist_px = (dx_uv * col_h).hypot(dy_uv * col_h);
                (corner_px - dist_px + 0.5).clamp(0.0, 1.0)
            } else {
                1.0
            };
            if edge_cov <= 0.0 {
                continue;
            }

            let v = (ty * (orig_h - 1.0)).clamp(0.0, orig_h - 1.0);
            let pixel = sample(cover, u, v);
            let mut r = (pixel[0] as f32 * shade_factor) as u8;
            let mut g = (pixel[1] as f32 * shade_factor) as u8;
            let mut b = (pixel[2] as f32 * shade_factor) as u8;
            let a = ((pixel[3] as f32) * edge_cov) as u8;
            if let Some([rr, rg, rb]) = ring {
                // Signed-distance inset ring.
                let qx = (sx as f32 - card_cx).abs() - (card_w2 - corner_px);
                let qy = (sy as f32 - center_y).abs() - (half_h - corner_px);
                let dist = qx.max(0.0).hypot(qy.max(0.0)) + qx.max(qy).min(0.0) - corner_px;
                if dist >= -ring_w {
                    r = rr;
                    g = rg;
                    b = rb;
                }
            }
            blend_pixel(buffer, buf_w, sx as u32, sy as u32, [r, g, b, a]);
        }

        let refl_h = (col_h * 0.14).min(26.0 * scale);
        if refl_h > 1.0 {
            let ry0 = cur_yb + refl_gap;
            let r_start = (ry0.ceil() as i32).max(0);
            let r_end = ((ry0 + refl_h).floor() as i32).min(buf_h as i32 - 1);
            for sy in r_start..=r_end {
                let rt = ((sy as f32 - ry0) / refl_h).clamp(0.0, 1.0);
                let ty_src = (1.0 - rt * (refl_h / col_h)).clamp(0.0, 1.0);
                let dy_uv = ((ty_src - 0.5).abs() - (0.5 - corner_uv)).max(0.0);
                let edge_cov = if dx_uv > 0.0 && dy_uv > 0.0 {
                    let dist_px = (dx_uv * col_h).hypot(dy_uv * col_h);
                    (corner_px - dist_px + 0.5).clamp(0.0, 1.0)
                } else {
                    1.0
                };
                if edge_cov <= 0.0 {
                    continue;
                }
                let f = 1.0 - rt;
                let fade = refl_alpha * f * f * edge_cov;
                if fade <= 0.005 {
                    continue;
                }
                let v = (ty_src * (orig_h - 1.0)).clamp(0.0, orig_h - 1.0);
                let pixel = sample(cover, u, v);
                let r = (pixel[0] as f32 * shade_factor) as u8;
                let g = (pixel[1] as f32 * shade_factor) as u8;
                let b = (pixel[2] as f32 * shade_factor) as u8;
                let a = ((pixel[3] as f32) * fade) as u8;
                blend_pixel(buffer, buf_w, sx as u32, sy as u32, [r, g, b, a]);
            }
        }
    }
}

/// Bilinear sample of a nonempty card.
#[inline(always)]
fn sample(img: &SharedPixelBuffer<Rgba8Pixel>, u: f32, v: f32) -> [u8; 4] {
    let max_x = img.width() - 1;
    let max_y = img.height() - 1;
    let x0 = (u as u32).min(max_x);
    let y0 = (v as u32).min(max_y);
    let x1 = (x0 + 1).min(max_x);
    let y1 = (y0 + 1).min(max_y);

    let fx = u - x0 as f32;
    let fy = v - y0 as f32;
    let ifx = 1.0 - fx;
    let ify = 1.0 - fy;
    let w00 = ifx * ify;
    let w10 = fx * ify;
    let w01 = ifx * fy;
    let w11 = fx * fy;

    let bytes = img.as_bytes();
    let offset = |x: u32, y: u32| (y as usize * img.width() as usize + x as usize) * 4;
    let [a, b, c, d] = [
        offset(x0, y0),
        offset(x1, y0),
        offset(x0, y1),
        offset(x1, y1),
    ];
    std::array::from_fn(|i| {
        (bytes[a + i] as f32 * w00
            + bytes[b + i] as f32 * w10
            + bytes[c + i] as f32 * w01
            + bytes[d + i] as f32 * w11) as u8
    })
}

/// Alpha composite onto the opaque backing store.
#[inline]
fn blend_pixel(buffer: &mut [u8], width: u32, x: u32, y: u32, rgba: [u8; 4]) {
    if rgba[3] == 0 {
        return;
    }
    let offset = (y as usize * width as usize + x as usize) * 4;
    let dest = &mut buffer[offset..offset + 3];
    if rgba[3] == 255 {
        dest.copy_from_slice(&rgba[..3]);
    } else {
        let alpha = rgba[3] as f32 / 255.0;
        for (old, new) in dest.iter_mut().zip(rgba) {
            *old = (*old as f32 * (1.0 - alpha) + new as f32 * alpha) as u8;
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    const BG: [u8; 3] = [241, 235, 229];

    fn solid(r: u8, g: u8, b: u8, a: u8) -> Card {
        let mut pixels = SharedPixelBuffer::new(2, 2);
        pixels.make_mut_slice().fill(Rgba8Pixel::new(r, g, b, a));
        Card::new(pixels)
    }

    fn settle(flow: &mut CoverFlow) {
        for _ in 0..180 {
            flow.step(1000.0 / 60.0);
        }
        assert!(!flow.is_active());
        assert!(!flow.step(16.0));
    }

    #[test]
    fn projection_overlap_reflection_and_outline() {
        let mut flow = CoverFlow::default();
        flow.set_items(vec![
            solid(255, 0, 0, 255),
            solid(0, 255, 0, 255),
            solid(0, 0, 255, 255),
        ]);
        flow.set_target(1);
        settle(&mut flow);
        let frame = flow.render(360, 274, BG);
        let px = |x: usize, y: usize| frame.as_slice()[y * 360 + x];
        assert!(px(45, 135).r > 180 && px(45, 135).b < 20);
        assert!(px(28, 50).r > 180 && px(28, 50).g < 20);
        assert!(px(66, 50).g > 180);
        assert_eq!(px(180, 135), Rgba8Pixel::new(0, 255, 0, 255));
        assert!(px(315, 135).b > 180 && px(315, 135).r < 20);
        assert!(px(180, 252).g > px(180, 252).r.saturating_add(10));
        flow.set_items(vec![solid(0, 255, 0, 255).with_ring([255, 0, 0])]);
        let frame = flow.render(360, 274, BG);
        assert_eq!(
            frame.as_slice()[135 * 360 + 73],
            Rgba8Pixel::new(255, 0, 0, 255)
        );
        assert_eq!(
            frame.as_slice()[135 * 360 + 180],
            Rgba8Pixel::new(0, 255, 0, 255)
        );
    }

    #[test]
    fn loading_window_transparency_and_reuse() {
        let mut flow = CoverFlow::default();
        let mut frame = flow.render(360, 274, BG);
        let center = 135 * 360 + 180;
        let bg = Rgba8Pixel::new(241, 235, 229, 255);
        assert!(frame.as_slice().iter().all(|p| *p == bg));
        assert_eq!(flow.index(), None);
        flow.set_window(1_000, 900, vec![solid(255, 0, 0, 128)]);
        flow.jump_to(900);
        flow.render_into(&mut frame, BG);
        assert_eq!(
            frame.as_slice()[center],
            Rgba8Pixel::new(248, 117, 114, 255)
        );
        assert_eq!(frame.as_slice()[135 * 360 + 20], bg);
        // No unseen carousel entries or stale pixels when a new window is loaded.
        flow.set_window(1_000, 200, vec![solid(255, 0, 0, 255)]);
        flow.render_into(&mut frame, BG);
        assert_eq!(frame.as_slice()[center], bg);
        flow.set_items(vec![Card::new(SharedPixelBuffer::new(0, 0))]);
        assert_eq!(flow.render(1, 1, BG).as_slice(), &[bg]);
        assert!(flow.render(0, 0, BG).as_slice().is_empty());
    }

    #[test]
    fn large_virtualized_deck_can_settle() {
        let mut flow = CoverFlow::default();
        flow.set_window(100_000, 90_000, vec![solid(255, 0, 0, 255)]);
        flow.jump_to(89_999);
        flow.set_target(90_000);
        settle(&mut flow);
        assert_eq!(flow.index(), Some(90_000));
        assert_eq!(flow.position, 90_000.0);
    }

    #[test]
    fn drag_tap_cancel_inertia_and_retarget() {
        let mut flow = CoverFlow::default();
        flow.set_items(vec![solid(0, 0, 0, 255); 5]);
        flow.begin_drag();
        flow.drag_by(-2.0, 360.0);
        assert_eq!(flow.end_drag(6.0), None);
        flow.begin_drag();
        flow.drag_by(-96.0, 360.0);
        flow.step(16.0);
        assert!(flow.position > 0.0);
        flow.cancel_drag();
        settle(&mut flow);
        assert_eq!(flow.index(), Some(0));
        flow.begin_drag();
        flow.drag_by(-96.0, 360.0);
        assert_eq!(flow.end_drag(6.0), Some(4));
        settle(&mut flow);
        flow.set_target(3);
        flow.step(16.0);
        let mid = flow.position;
        assert!(mid > 3.0 && mid < 4.0);
        flow.set_target(0);
        flow.step(16.0);
        assert!(flow.position < mid);
        flow.begin_drag();
        flow.set_items(vec![]);
        assert_eq!(flow.end_drag(0.0), None);
        assert_eq!(flow.index(), None);
        assert!(!flow.is_active());
    }
}
