// BLOCK EXPRESS — Cloche de vent (voxel Îles célestes, GeoMeshy).
// 22 boxes = 264 triangles (target 100, max 300), scaled 0.75. Cloud frame, golden bell and star finial.

const TITLE = "BLOCK EXPRESS — Cloche de vent (voxel)";
const STYLE = "studio";

fn p(w, h, d, color, x, y, z) { box(w, h, d, color).move(x, y, z) }

fn build() {
    let cloud = hx(0xF6F2FC);
    let cloudShade = hx(0xD2DCF4);
    let cloudPink = hx(0xF8E0EC);
    let marble = hx(0xDCE2F0);
    let marbleDark = hx(0x8892BC);
    let gold = hx(0xFAD878);
    let goldLight = hx(0xFFEEA0);
    let goldDark = hx(0xBE9440);
    let sky = hx(0x9ED4FA);
    let glow = hx(0xFFF4BE);
    let ether = hx(0xB2A4F8);

    let a = [];
    // Cloud base.
    a.push(p(2.3, 0.4, 2.3, cloud, 0, 0.2, 0));
    a.push(p(1.8, 0.3, 1.8, cloudShade, 0, 0.55, 0));
    a.push(p(2.6, 0.26, 1.2, cloudPink, 0, 0.28, 0));
    // Posts.
    a.push(p(0.38, 2.25, 0.38, marble, -0.85, 1.75, 0));
    a.push(p(0.38, 2.25, 0.38, marble, 0.85, 1.75, 0));
    a.push(p(0.5, 0.28, 0.5, marbleDark, -0.85, 2.97, 0));
    a.push(p(0.5, 0.28, 0.5, marbleDark, 0.85, 2.97, 0));
    // Crossbar and cloud cap.
    a.push(p(2.0, 0.32, 0.48, marbleDark, 0, 2.78, 0));
    a.push(p(2.45, 0.3, 1.0, cloud, 0, 3.28, 0));
    a.push(p(1.5, 0.28, 1.4, cloudShade, 0, 3.16, 0.3));
    // Bell.
    a.push(p(0.34, 0.35, 0.34, goldDark, 0, 2.55, 0));
    a.push(p(0.7, 0.45, 0.7, gold, 0, 2.2, 0));
    a.push(p(1.05, 0.7, 1.05, gold, 0, 1.85, 0));
    a.push(p(1.35, 0.24, 1.35, goldLight, 0, 1.4, 0));
    a.push(p(0.34, 0.36, 0.34, goldDark, 0, 1.12, 0));
    // Side ribbons and wind swirls.
    a.push(p(0.22, 0.85, 0.3, sky, -1.05, 1.55, 0.18));
    a.push(p(0.22, 0.85, 0.3, ether, 1.05, 1.55, 0.18));
    a.push(p(1.4, 0.16, 0.4, sky, -0.55, 1.0, 0.25));
    // Star finial and emblem.
    a.push(p(0.5, 1.0, 0.32, goldLight, 0, 3.88, 0));
    a.push(p(1.0, 0.38, 0.32, goldLight, 0, 3.92, 0));
    a.push(p(0.34, 0.34, 0.38, glow, 0, 3.92, 0));
    a.push(p(0.46, 0.46, 0.18, ether, 0, 2.78, 0.27));

    join(a).scale(0.75, 0.75, 0.75).named("cloche_vent")
}
