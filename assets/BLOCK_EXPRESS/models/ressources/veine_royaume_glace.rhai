// BLOCK EXPRESS — Grande veine co-op Royaume glacé (voxel, GeoMeshy).
// 32 boxes = 384 triangles (coop_vein target 300, max 500). Arche de glace et grand gisement d'aurore.
const TITLE = "BLOCK EXPRESS — Veine co-op Royaume glacé (voxel)";
const STYLE = "studio";
fn build() {
    let snow = hx(0xE8F2FC); let snowShade = hx(0xC8DAEC); let ice = hx(0x84CEF4);
    let iceLight = hx(0xCEEBFC); let iceDark = hx(0x5692CC); let rock = hx(0x768CB8);
    let aurora = hx(0xA0ECBE); let mint = hx(0xD8FCEA); let violet = hx(0xBA9AF0);
    let glow = hx(0xF4FFF8);
    let p = [];
    p.push(box(6.4, 0.7, 6.2, snowShade).move(0, 0.35, 0));
    p.push(box(5.6, 0.6, 5.4, snow).move(0, 1.0, 0));
    p.push(box(4.4, 0.5, 4.2, ice).move(0, 1.55, 0));
    p.push(box(1.6, 3.2, 1.6, ice).move(-2.45, 3.1, 0.3));
    p.push(box(1.2, 1.0, 1.2, iceLight).move(-2.45, 5.1, 0.3));
    p.push(box(1.5, 2.8, 1.5, iceDark).move(2.45, 2.9, -0.3));
    p.push(box(1.1, 0.9, 1.1, iceLight).move(2.45, 4.75, -0.3));
    p.push(box(1.4, 2.2, 1.4, rock).move(0.2, 2.6, 2.5));
    p.push(box(1.3, 2.0, 1.3, iceDark).move(-0.4, 2.5, -2.5));
    p.push(box(2.0, 3.6, 2.0, aurora).move(0, 3.55, 0));
    p.push(box(1.4, 1.4, 1.4, mint).move(0, 6.1, 0));
    p.push(box(0.8, 0.8, 0.8, glow).move(0, 7.15, 0).glowing());
    p.push(box(1.4, 2.7, 1.4, violet).move(-2.0, 3.0, 0.5));
    p.push(box(0.85, 0.85, 0.85, mint).move(-2.0, 4.75, 0.5));
    p.push(box(1.35, 2.5, 1.35, aurora).move(2.0, 2.95, -0.4));
    p.push(box(0.8, 0.8, 0.8, mint).move(2.0, 4.5, -0.4));
    p.push(box(1.15, 2.0, 1.15, aurora).move(0.35, 2.8, 2.0));
    p.push(box(0.7, 0.7, 0.7, mint).move(0.35, 4.15, 2.0));
    p.push(box(1.15, 1.9, 1.15, violet).move(-0.3, 2.75, -2.0));
    p.push(box(0.7, 0.65, 0.7, mint).move(-0.3, 4.0, -2.0));
    p.push(box(0.7, 1.5, 0.7, iceLight).move(1.75, 2.15, 1.65));
    p.push(box(0.65, 1.3, 0.65, violet).move(-1.65, 2.1, 1.75));
    p.push(box(0.7, 1.2, 0.7, aurora).move(1.55, 2.05, -1.75));
    p.push(box(0.6, 1.1, 0.6, iceLight).move(-1.75, 2.0, -1.35));
    p.push(box(0.5, 0.9, 0.5, ice).move(0.65, 2.6, 2.85));
    p.push(box(0.45, 0.45, 0.45, glow).move(1.0, 4.9, 1.0).glowing());
    p.push(box(0.4, 0.4, 0.4, glow).move(-1.9, 4.2, 1.2).glowing());
    p.push(box(0.4, 0.4, 0.4, glow).move(1.9, 3.7, -1.0).glowing());
    p.push(box(0.35, 0.35, 0.35, glow).move(-0.8, 2.7, -2.5).glowing());
    p.push(box(0.65, 0.4, 0.65, iceLight).move(2.75, 1.35, 1.0));
    p.push(box(0.55, 0.35, 0.55, snow).move(-1.1, 1.25, 2.8));
    p.push(box(0.6, 0.35, 0.6, iceDark).move(2.7, 1.2, -1.2));
    join(p).named("veine_royaume_glace")
}
