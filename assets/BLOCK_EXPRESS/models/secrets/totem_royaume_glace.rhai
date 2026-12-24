// BLOCK EXPRESS — Socle de givre (voxel Royaume glacé, GeoMeshy).
// 21 boxes = 252 triangles (target 100, max 300), scaled 0.75. Ice pillar with aurora crystal and icicles.

const TITLE = "BLOCK EXPRESS — Socle de givre (voxel)";
const STYLE = "studio";

fn p(w, h, d, color, x, y, z) { box(w, h, d, color).move(x, y, z) }

fn build() {
    let iceDark = hx(0x3A5476);
    let ice = hx(0x6C9ED0);
    let iceMid = hx(0x86B6E2);
    let iceLight = hx(0xC6ECFC);
    let snow = hx(0xF2F8FE);
    let snowShade = hx(0xD2E4F4);
    let rock = hx(0x4E5C7A);
    let aurora = hx(0xA0ECDC);
    let glow = hx(0xE0FBFF);
    let dark = hx(0x2E4260);

    let a = [];
    // Frozen stone base.
    a.push(p(2.4, 0.5, 2.4, rock, 0, 0.25, 0));
    a.push(p(1.95, 0.35, 1.95, iceDark, 0, 0.675, 0));
    a.push(p(1.1, 1.85, 1.1, ice, 0, 1.72, 0));
    // Ice body and head.
    a.push(p(1.5, 1.5, 1.4, iceMid, 0, 3.4, 0));
    a.push(p(1.68, 0.3, 1.58, snowShade, 0, 4.25, 0));
    a.push(p(1.9, 1.45, 1.8, iceLight, 0, 5.05, 0));
    // Snow cap and crystal tip.
    a.push(p(2.15, 0.42, 2.05, snow, 0, 5.92, 0));
    a.push(p(1.1, 0.32, 1.1, snowShade, 0, 6.28, 0));
    a.push(p(0.55, 0.9, 0.55, aurora, 0, 6.86, 0));
    // Side icicle fins.
    a.push(p(0.42, 1.55, 0.55, ice, -1.14, 5.0, 0.1));
    a.push(p(0.42, 1.55, 0.55, ice, 1.14, 5.0, 0.1));
    a.push(p(0.25, 0.75, 0.3, iceLight, -1.14, 4.0, 0.15));
    a.push(p(0.25, 0.75, 0.3, iceLight, 1.14, 4.0, 0.15));
    // Face.
    a.push(p(0.38, 0.3, 0.18, aurora, -0.45, 5.2, 0.92));
    a.push(p(0.38, 0.3, 0.18, aurora, 0.45, 5.2, 0.92));
    a.push(p(1.15, 0.26, 0.2, iceDark, 0, 5.6, 0.9));
    a.push(p(0.65, 0.26, 0.2, snow, 0, 4.76, 0.91));
    // Aurora crystal and snow drift.
    a.push(p(0.62, 0.95, 0.2, aurora, 0, 3.42, 0.79));
    a.push(p(0.3, 0.3, 0.24, glow, 0, 4.52, 0.86));
    a.push(p(0.85, 0.38, 0.6, snow, -0.9, 0.98, 0.55));
    a.push(p(0.95, 1.3, 0.35, iceDark, 0.1, 3.95, -0.88));

    join(a).scale(0.75, 0.75, 0.75).named("totem_royaume_glace")
}
