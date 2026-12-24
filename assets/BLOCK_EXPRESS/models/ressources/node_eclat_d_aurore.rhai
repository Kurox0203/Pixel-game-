// BLOCK EXPRESS — Nœud rare Éclat d'Aurore (voxel, GeoMeshy).
// 18 boxes = 216 triangles (rare_node target 150, max 300). Cristaux d'aurore verte et violette sur glace.
const TITLE = "BLOCK EXPRESS — Nœud Éclat d'Aurore (voxel)";
const STYLE = "studio";
fn build() {
    let ice = hx(0x84CEF4); let iceLight = hx(0xCEEBFC); let iceDark = hx(0x5692CC);
    let snow = hx(0xE8F2FC); let aurora = hx(0xA0ECBE); let mint = hx(0xD0FCE2);
    let violet = hx(0xBA9AF0); let glow = hx(0xF4FFF8);
    let p = [];
    p.push(box(4.6, 0.6, 4.4, snow).move(0, 0.3, 0));
    p.push(box(3.8, 0.5, 3.6, ice).move(0, 0.85, 0));
    p.push(box(2.6, 0.4, 2.4, iceLight).move(0, 1.3, 0));
    p.push(box(1.5, 0.35, 1.3, iceDark).move(-1.5, 0.95, 1.2));
    p.push(box(1.5, 2.6, 1.5, aurora).move(0, 2.85, 0));
    p.push(box(0.9, 0.9, 0.9, mint).move(0, 4.6, 0));
    p.push(box(1.0, 1.8, 1.0, violet).move(-1.35, 2.15, 0.4));
    p.push(box(0.6, 0.6, 0.6, mint).move(-1.35, 3.35, 0.4));
    p.push(box(0.95, 1.6, 0.95, aurora).move(1.25, 2.05, -0.35));
    p.push(box(0.55, 0.55, 0.55, mint).move(1.25, 3.1, -0.35));
    p.push(box(0.75, 1.15, 0.75, mint).move(0.35, 1.95, 1.45));
    p.push(box(0.65, 1.0, 0.65, violet).move(-0.5, 1.9, -1.4));
    p.push(box(0.5, 0.5, 0.5, glow).move(0, 3.15, 0.82).glowing());
    p.push(box(0.4, 0.4, 0.4, glow).move(-1.35, 2.5, 0.95).glowing());
    p.push(box(0.35, 0.35, 0.35, glow).move(1.25, 2.2, 0.2).glowing());
    p.push(box(0.5, 0.35, 0.5, violet).move(1.75, 1.15, 1.0));
    p.push(box(0.45, 0.3, 0.45, iceLight).move(-1.75, 1.1, -0.9));
    p.push(box(0.7, 0.3, 0.6, snow).move(-0.7, 0.8, 1.65));
    join(p).named("node_eclat_d_aurore")
}
